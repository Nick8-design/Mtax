import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/provider.dart';
import '../../data/status_filters.dart';
import '../../theme/app_theme.dart';
import '../components/return_list_tile.dart';
import '../components/state_views.dart';

class ReturnsListPage extends ConsumerStatefulWidget {
  const ReturnsListPage({super.key});

  @override
  ConsumerState<ReturnsListPage> createState() => _ReturnsListPageState();
}

class _ReturnsListPageState extends ConsumerState<ReturnsListPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(searchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleManualSync() async {
    final userId = ref.read(authNotifierProvider).user?.id ?? 'default_user';
    final syncService = ref.read(syncServiceProvider);
    final payeService = ref.read(payeServiceProvider);

    final syncedCount = await syncService.syncPendingDrafts(
      userId: userId,
      payeService: payeService,
    );

    if (mounted) {
      if (syncedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$syncedCount offline draft(s) synced successfully!'),
            backgroundColor: AppTheme.accentTeal,
          ),
        );
        ref.invalidate(returnsListProvider);
        ref.invalidate(pendingSyncCountProvider);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No pending offline drafts to sync.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final returnsAsync = ref.watch(returnsListProvider);
    final activeFilter = ref.watch(statusFilterProvider);
    final pendingCountAsync = ref.watch(pendingSyncCountProvider);
    final pendingCount = pendingCountAsync.value ?? 0;
    final currentUser = ref.watch(authNotifierProvider).user;

    // Listen for connectivity restoration to trigger auto-sync
    ref.listen<AsyncValue<List<ConnectivityResult>>>(connectivityProvider, (previous, next) {
      if (next.value != null &&
          !next.value!.contains(ConnectivityResult.none) &&
          pendingCount > 0) {
        _handleManualSync();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('PAYE Returns Helper'),
            if (currentUser != null)
              Text(
                'User: ${currentUser.fullName}',
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
          ],
        ),
        actions: [
          if (pendingCount > 0)
            IconButton(
              icon: Badge(
                label: Text('$pendingCount'),
                child: const Icon(Icons.sync),
              ),
              tooltip: 'Sync Offline Drafts',
              onPressed: _handleManualSync,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Returns',
            onPressed: () => ref.invalidate(returnsListProvider),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await ref.read(authNotifierProvider.notifier).logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Non-blocking offline banner if displaying cached data offline
          returnsAsync.when(
            data: (data) {
              if (data.isOffline) {
                return Container(
                  width: double.infinity,
                  color: Colors.amber.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off, size: 16, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'Showing cached data — offline',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (err, stack) => const SizedBox.shrink(),
          ),

          // Search & Filter Header Container
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                // Search TextField
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by Taxpayer Name or KRA PIN...',
                    prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: AppTheme.textMuted),
                            onPressed: () {
                              _searchController.clear();
                              ref.read(searchQueryProvider.notifier).state = '';
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    ref.read(searchQueryProvider.notifier).state = value;
                  },
                ),
                const SizedBox(height: 12),
                // Status Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ReturnStatusFilter.values.map((filter) {
                      final isSelected = activeFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          label: Text(filter.label),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              ref.read(statusFilterProvider.notifier).state = filter;
                            }
                          },
                          selectedColor: AppTheme.primaryNavy,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppTheme.textDark,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          backgroundColor: const Color(0xFFF1F5F9),
                          checkmarkColor: Colors.white,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Returns List Body
          Expanded(
            child: returnsAsync.when(
              data: (data) {
                final returns = data.returns;
                if (returns.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async => ref.invalidate(returnsListProvider),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.5,
                        alignment: Alignment.center,
                        child: EmptyStateView(
                          title: 'No PAYE Returns Found',
                          message: _searchController.text.isNotEmpty || activeFilter != ReturnStatusFilter.all
                              ? 'No returns match your current search query or filter.'
                              : 'You have not created any PAYE returns yet.',
                          buttonText: 'File New PAYE Return',
                          onAction: () {
                            ref.read(returnFormNotifierProvider.notifier).reset();
                            context.push('/new');
                          },
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(returnsListProvider),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 80),
                    itemCount: returns.length,
                    itemBuilder: (context, index) {
                      final item = returns[index];
                      return ReturnListTile(
                        payeReturn: item,
                        onTap: () {
                          if (item.isSubmitted) {
                            context.push('/return/${item.id ?? item.localId}');
                          } else {
                            // Edit draft
                            ref.read(returnFormNotifierProvider.notifier).loadFromReturn(item);
                            context.push('/edit/${item.id ?? item.localId}');
                          }
                        },
                      );
                    },
                  ),
                );
              },
              loading: () => const LoadingStateView(message: 'Fetching PAYE returns...'),
              error: (err, stack) => ErrorStateView(
                errorMessage: err.toString(),
                onRetry: () => ref.invalidate(returnsListProvider),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ref.read(returnFormNotifierProvider.notifier).reset();
          context.push('/new');
        },
        backgroundColor: AppTheme.primaryNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Return'),
      ),
    );
  }
}
