// Riverpod providers for the pending-upload queue. SyncStatusNotifier watches
// the pending Hive box, so the count updates whenever a record is added.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../repositories/pending_sync_repository.dart';

/// Hive boxes. main() opens them and supplies them via ProviderScope overrides.
final pendingBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('pendingBoxProvider must be overridden'),
);

final syncedBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('syncedBoxProvider must be overridden'),
);

/// How long the fake background sync "takes". Tests override it with zero.
final syncDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 700),
);

final pendingSyncRepositoryProvider = Provider<PendingSyncRepository>(
  (ref) => PendingSyncRepository(
    pendingBox: ref.watch(pendingBoxProvider),
    syncedBox: ref.watch(syncedBoxProvider),
  ),
);

class SyncStatus {
  final int pendingCount;
  final int syncedCount;
  final bool isSyncing;

  const SyncStatus({
    required this.pendingCount,
    required this.syncedCount,
    required this.isSyncing,
  });
}

class SyncStatusNotifier extends StateNotifier<SyncStatus> {
  final PendingSyncRepository _repository;
  final Duration _simulatedDelay;
  late final StreamSubscription<BoxEvent> _subscription;

  SyncStatusNotifier(
    PendingSyncRepository repository, {
    required Duration simulatedDelay,
  })  : _repository = repository,
        _simulatedDelay = simulatedDelay,
        super(SyncStatus(
          pendingCount: repository.pendingCount,
          syncedCount: repository.syncedCount,
          isSyncing: false,
        )) {
    // Any change to the pending box refreshes the count.
    _subscription = _repository.watchPending().listen((_) => _refresh());
  }

  void _refresh({bool? isSyncing}) {
    if (!mounted) return;
    state = SyncStatus(
      pendingCount: _repository.pendingCount,
      syncedCount: _repository.syncedCount,
      isSyncing: isSyncing ?? state.isSyncing,
    );
  }

  /// Adds a record ID to the pending queue.
  Future<void> enqueue(String recordId) async {
    await _repository.enqueue(recordId);
    _refresh();
  }

  /// Mock background sync. Returns how many records were synced.
  Future<int> retrySync() async {
    if (state.isSyncing) return 0;
    _refresh(isSyncing: true);
    try {
      await Future<void>.delayed(_simulatedDelay);
      return await _repository.syncAll();
    } finally {
      _refresh(isSyncing: false);
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final syncStatusProvider =
    StateNotifierProvider<SyncStatusNotifier, SyncStatus>(
  (ref) => SyncStatusNotifier(
    ref.watch(pendingSyncRepositoryProvider),
    simulatedDelay: ref.watch(syncDelayProvider),
  ),
);
