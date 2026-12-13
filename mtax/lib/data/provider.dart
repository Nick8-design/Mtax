import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../network/auth_service.dart';
import '../network/paye_service.dart';
import 'local_cache_service.dart';
import 'model/paye_return.dart';
import 'model/user.dart';
import 'status_filters.dart';
import 'sync_service.dart';

// Services
final localCacheServiceProvider = Provider<LocalCacheService>((ref) => LocalCacheService());
final syncServiceProvider = Provider<SyncService>((ref) => SyncService());

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  client.onUnauthorized = () {
    ref.read(authNotifierProvider.notifier).logout();
  };
  return client;
});

final authServiceProvider = Provider<AuthService>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthService(client: client);
});

final payeServiceProvider = Provider<PayeService>((ref) {
  final client = ref.watch(apiClientProvider);
  return PayeService(client: client);
});

// Connectivity Provider
final connectivityProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

// Authentication State & Notifier
class AuthState {
  final bool isAuthenticated;
  final User? user;
  final String? token;
  final bool isLoading;
  final bool isInitialized;
  final String? errorMessage;

  const AuthState({
    this.isAuthenticated = false,
    this.user,
    this.token,
    this.isLoading = false,
    this.isInitialized = false,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    User? user,
    String? token,
    bool? isLoading,
    bool? isInitialized,
    String? errorMessage,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      token: token ?? this.token,
      isLoading: isLoading ?? this.isLoading,
      isInitialized: isInitialized ?? this.isInitialized,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService authService;
  final Ref ref;

  AuthNotifier(this.authService, this.ref) : super(const AuthState()) {
    _initAuth();
  }

  Future<void> _initAuth() async {
    state = state.copyWith(isLoading: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final userRaw = prefs.getString('cached_user');

      if (token != null && token.isNotEmpty) {
        User? cachedUser;
        if (userRaw != null && userRaw.isNotEmpty) {
          try {
            cachedUser = User.fromJson(jsonDecode(userRaw));
          } catch (_) {}
        }

        state = state.copyWith(
          isAuthenticated: true,
          token: token,
          user: cachedUser ?? const User(id: 'default_user', fullName: 'Taxpayer User', email: ''),
          isLoading: false,
          isInitialized: true,
        );

        // Try background refresh of profile
        try {
          final me = await authService.getMe();
          await prefs.setString('cached_user', jsonEncode(me.toJson()));
          state = state.copyWith(user: me);
        } catch (_) {}
      } else {
        state = state.copyWith(
          isAuthenticated: false,
          user: null,
          token: null,
          isLoading: false,
          isInitialized: true,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isAuthenticated: false,
        isLoading: false,
        isInitialized: true,
      );
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await authService.login(email: email, password: password);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', res.token);
      await prefs.setString('cached_user', jsonEncode(res.user.toJson()));

      state = state.copyWith(
        isAuthenticated: true,
        user: res.user,
        token: res.token,
        isLoading: false,
      );

      ref.invalidate(returnsListProvider);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await authService.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', res.token);
      await prefs.setString('cached_user', jsonEncode(res.user.toJson()));

      state = state.copyWith(
        isAuthenticated: true,
        user: res.user,
        token: res.token,
        isLoading: false,
      );

      ref.invalidate(returnsListProvider);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<void> logout() async {
    final userId = state.user?.id ?? 'default_user';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('cached_user');

    final cache = ref.read(localCacheServiceProvider);
    await cache.clearCache(userId);

    state = const AuthState(isInitialized: true);
    ref.invalidate(returnsListProvider);
  }
}

final StateNotifierProvider<AuthNotifier, AuthState> authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final service = ref.watch(authServiceProvider);
  return AuthNotifier(service, ref);
});

// Search & Filter state providers
final searchQueryProvider = StateProvider<String>((ref) => '');
final statusFilterProvider = StateProvider<ReturnStatusFilter>((ref) => ReturnStatusFilter.all);

// Pending Offline Sync Count Provider
final pendingSyncCountProvider = FutureProvider<int>((ref) async {
  final syncService = ref.watch(syncServiceProvider);
  final userId = ref.watch(authNotifierProvider).user?.id ?? 'default_user';
  final pending = await syncService.getPendingDrafts(userId);
  return pending.length;
});

// Returns List State Result with Offline Flag
class ReturnsListStateData {
  final List<PayeReturn> returns;
  final bool isOffline;

  const ReturnsListStateData({
    required this.returns,
    this.isOffline = false,
  });
}

// Returns list provider with local caching & offline draft merging
final returnsListProvider = FutureProvider.autoDispose<ReturnsListStateData>((ref) async {
  final payeService = ref.watch(payeServiceProvider);
  final cacheService = ref.watch(localCacheServiceProvider);
  final syncService = ref.watch(syncServiceProvider);
  final search = ref.watch(searchQueryProvider);
  final filter = ref.watch(statusFilterProvider);
  final userId = ref.watch(authNotifierProvider).user?.id ?? 'default_user';

  // 1. Get cached returns & pending offline drafts
  final cachedReturns = await cacheService.getCachedReturns(userId) ?? [];
  final pendingDrafts = await syncService.getPendingDrafts(userId);

  List<PayeReturn> mergedList(List<PayeReturn> serverItems) {
    final Map<String, PayeReturn> map = {};
    for (final item in serverItems) {
      map[item.id ?? item.localId ?? ''] = item;
    }
    for (final draft in pendingDrafts) {
      if (draft.pendingAction == 'delete') {
        map.remove(draft.id);
        map.remove(draft.localId);
      } else {
        map[draft.id ?? draft.localId ?? ''] = draft;
      }
    }
    var list = map.values.toList();

    if (filter.apiValue != null) {
      list = list.where((r) => r.status.toLowerCase() == filter.apiValue!.toLowerCase()).toList();
    }
    if (search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      list = list
          .where((r) =>
              r.taxpayerName.toLowerCase().contains(q) ||
              r.kraPin.toLowerCase().contains(q))
          .toList();
    }
    return list;
  }

  // 2. Fetch fresh data from API
  try {
    final freshReturns = await payeService.getReturns(
      status: filter.apiValue,
      search: search,
    );

    await cacheService.saveReturns(userId, freshReturns);
    return ReturnsListStateData(
      returns: mergedList(freshReturns),
      isOffline: false,
    );
  } catch (e) {
    // If API fails / unreachable, return cached returns merged with pending drafts
    final localOnly = mergedList(cachedReturns);
    return ReturnsListStateData(
      returns: localOnly,
      isOffline: true,
    );
  }
});

// Single Return Detail provider
final returnDetailProvider = FutureProvider.autoDispose.family<PayeReturn, String>((ref, id) async {
  final payeService = ref.watch(payeServiceProvider);
  final cacheService = ref.watch(localCacheServiceProvider);
  final userId = ref.watch(authNotifierProvider).user?.id ?? 'default_user';

  try {
    final detail = await payeService.getReturnById(id);
    await cacheService.saveReturnDetail(userId, detail);
    return detail;
  } catch (e) {
    final cached = await cacheService.getCachedReturnDetail(userId, id);
    if (cached != null) return cached;
    rethrow;
  }
});

// Wizard / Return Form State
class ReturnFormState {
  final String? id;
  final String taxpayerName;
  final String kraPin;
  final String? email;
  final String month;
  final double grossSalary;
  final int currentStep;
  final String status;
  final PayeBreakdown? serverBreakdown;
  final bool isLoading;
  final String? errorMessage;
  final bool isSavedAsDraft;
  final bool isSubmitted;

  const ReturnFormState({
    this.id,
    this.taxpayerName = '',
    this.kraPin = '',
    this.email,
    this.month = '',
    this.grossSalary = 0.0,
    this.currentStep = 0,
    this.status = 'Draft',
    this.serverBreakdown,
    this.isLoading = false,
    this.errorMessage,
    this.isSavedAsDraft = false,
    this.isSubmitted = false,
  });

  ReturnFormState copyWith({
    String? id,
    String? taxpayerName,
    String? kraPin,
    String? email,
    String? month,
    double? grossSalary,
    int? currentStep,
    String? status,
    PayeBreakdown? serverBreakdown,
    bool? isLoading,
    String? errorMessage,
    bool? isSavedAsDraft,
    bool? isSubmitted,
  }) {
    return ReturnFormState(
      id: id ?? this.id,
      taxpayerName: taxpayerName ?? this.taxpayerName,
      kraPin: kraPin ?? this.kraPin,
      email: email ?? this.email,
      month: month ?? this.month,
      grossSalary: grossSalary ?? this.grossSalary,
      currentStep: currentStep ?? this.currentStep,
      status: status ?? this.status,
      serverBreakdown: serverBreakdown ?? this.serverBreakdown,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSavedAsDraft: isSavedAsDraft ?? this.isSavedAsDraft,
      isSubmitted: isSubmitted ?? this.isSubmitted,
    );
  }

  PayeReturn toPayeReturn() {
    return PayeReturn(
      id: id,
      taxpayerName: taxpayerName,
      kraPin: kraPin,
      email: email,
      month: month,
      grossSalary: grossSalary,
      status: status,
      breakdown: serverBreakdown,
    );
  }
}

class ReturnFormNotifier extends StateNotifier<ReturnFormState> {
  final PayeService payeService;
  final Ref ref;

  ReturnFormNotifier(this.payeService, this.ref) : super(const ReturnFormState());

  void setStep(int step) {
    state = state.copyWith(currentStep: step, errorMessage: null);
  }

  void updateDetails({
    required String name,
    required String kraPin,
    required String month,
    String? email,
  }) {
    state = state.copyWith(
      taxpayerName: name.trim(),
      kraPin: kraPin.trim().toUpperCase(),
      month: month.trim(),
      email: email?.trim(),
      errorMessage: null,
    );
  }

  void updateSalary(double grossSalary) {
    state = state.copyWith(
      grossSalary: grossSalary,
      errorMessage: null,
    );
  }

  void loadFromReturn(PayeReturn item) {
    state = ReturnFormState(
      id: item.id,
      taxpayerName: item.taxpayerName,
      kraPin: item.kraPin,
      email: item.email,
      month: item.month,
      grossSalary: item.grossSalary,
      status: item.status,
      serverBreakdown: item.breakdown,
      currentStep: 0,
      isLoading: false,
      errorMessage: null,
    );
  }

  void reset() {
    state = const ReturnFormState();
  }

  Future<void> calculateServerPaye() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final breakdown = await payeService.calculatePaye(state.grossSalary);
      state = state.copyWith(
        serverBreakdown: breakdown,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<bool> saveDraft() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final userId = ref.read(authNotifierProvider).user?.id ?? 'default_user';
    final syncService = ref.read(syncServiceProvider);

    try {
      final currentReturn = state.toPayeReturn().copyWith(status: 'Draft');
      PayeReturn saved;
      if (state.id != null && state.id!.isNotEmpty && !state.id!.startsWith('local_')) {
        saved = await payeService.updateDraft(state.id!, currentReturn);
      } else {
        saved = await payeService.createDraft(currentReturn);
      }

      state = state.copyWith(
        id: saved.id,
        status: 'Draft',
        serverBreakdown: saved.breakdown ?? state.serverBreakdown,
        isLoading: false,
        isSavedAsDraft: true,
      );

      ref.invalidate(returnsListProvider);
      return true;
    } catch (e) {
      // Offline fallback: Queue draft locally in SharedPreferences
      final localId = state.id ?? 'local_${DateTime.now().millisecondsSinceEpoch}';
      final draft = state.toPayeReturn().copyWith(
            id: localId,
            localId: localId,
            status: 'Draft',
            isSynced: false,
          );

      await syncService.enqueueDraft(
        userId: userId,
        draft: draft,
        action: state.id != null && !state.id!.startsWith('local_') ? 'update' : 'create',
      );

      state = state.copyWith(
        id: localId,
        status: 'Draft',
        isLoading: false,
        isSavedAsDraft: true,
      );

      ref.invalidate(returnsListProvider);
      ref.invalidate(pendingSyncCountProvider);
      return true;
    }
  }

  Future<bool> submitReturn() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      PayeReturn currentReturn = state.toPayeReturn();
      if (state.id == null || state.id!.isEmpty || state.id!.startsWith('local_')) {
        currentReturn = await payeService.createDraft(currentReturn);
      } else {
        currentReturn = await payeService.updateDraft(state.id!, currentReturn);
      }

      final submitted = await payeService.submitReturn(
        currentReturn.id!,
        currentReturn: currentReturn,
      );

      state = state.copyWith(
        id: submitted.id,
        status: 'Submitted',
        serverBreakdown: submitted.breakdown ?? state.serverBreakdown,
        isLoading: false,
        isSubmitted: true,
      );

      ref.invalidate(returnsListProvider);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<bool> deleteDraft(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final userId = ref.read(authNotifierProvider).user?.id ?? 'default_user';
    final syncService = ref.read(syncServiceProvider);

    try {
      if (!id.startsWith('local_')) {
        await payeService.deleteDraft(id);
      }
      await syncService.removePendingDraft(userId, id);
      state = state.copyWith(isLoading: false);
      ref.invalidate(returnsListProvider);
      ref.invalidate(pendingSyncCountProvider);
      return true;
    } catch (e) {
      // If offline delete, enqueue delete action
      await syncService.enqueueDraft(
        userId: userId,
        draft: state.toPayeReturn().copyWith(id: id),
        action: 'delete',
      );
      state = state.copyWith(isLoading: false);
      ref.invalidate(returnsListProvider);
      ref.invalidate(pendingSyncCountProvider);
      return true;
    }
  }
}

final returnFormNotifierProvider =
    StateNotifierProvider<ReturnFormNotifier, ReturnFormState>((ref) {
  final service = ref.watch(payeServiceProvider);
  return ReturnFormNotifier(service, ref);
});
