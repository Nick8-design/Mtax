import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/paye_service.dart';
import 'model/paye_return.dart';

class SyncService {
  static const String _queuePrefix = 'offline_drafts_';

  Future<void> savePendingDrafts(String userId, List<PayeReturn> drafts) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(drafts.map((d) => d.toJson()).toList());
    await prefs.setString('$_queuePrefix$userId', encoded);
  }

  Future<List<PayeReturn>> getPendingDrafts(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_queuePrefix$userId');
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((item) => PayeReturn.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> enqueueDraft({
    required String userId,
    required PayeReturn draft,
    required String action, // 'create', 'update', 'delete'
  }) async {
    final existing = await getPendingDrafts(userId);

    final localId = draft.localId ?? draft.id ?? 'local_${DateTime.now().millisecondsSinceEpoch}';
    final updatedItem = draft.copyWith(
      id: draft.id ?? localId,
      localId: localId,
      isSynced: false,
      pendingAction: action,
    );

    final index = existing.indexWhere(
        (item) => item.id == updatedItem.id || item.localId == updatedItem.localId);

    if (index >= 0) {
      existing[index] = updatedItem;
    } else {
      existing.add(updatedItem);
    }

    await savePendingDrafts(userId, existing);
  }

  Future<void> removePendingDraft(String userId, String id) async {
    final existing = await getPendingDrafts(userId);
    existing.removeWhere((item) => item.id == id || item.localId == id);
    await savePendingDrafts(userId, existing);
  }

  Future<int> syncPendingDrafts({
    required String userId,
    required PayeService payeService,
  }) async {
    final pending = await getPendingDrafts(userId);
    if (pending.isEmpty) return 0;

    int syncedCount = 0;
    final remaining = <PayeReturn>[];

    for (final item in pending) {
      try {
        if (item.pendingAction == 'create') {
          await payeService.createDraft(item.copyWith(id: null));
          syncedCount++;
        } else if (item.pendingAction == 'update') {
          if (item.id != null && !item.id!.startsWith('local_')) {
            await payeService.updateDraft(item.id!, item);
            syncedCount++;
          } else {
            await payeService.createDraft(item.copyWith(id: null));
            syncedCount++;
          }
        } else if (item.pendingAction == 'delete') {
          if (item.id != null && !item.id!.startsWith('local_')) {
            await payeService.deleteDraft(item.id!);
          }
          syncedCount++;
        }
      } catch (e) {
        // If sync failed for this item, keep it in queue to retry later
        remaining.add(item);
      }
    }

    await savePendingDrafts(userId, remaining);
    return syncedCount;
  }
}
