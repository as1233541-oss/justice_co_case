// Sync routine: sends every unsynced order to the (fake) endpoint and marks it
// synced when the endpoint accepts it. It runs when an order is placed, when
// the device comes back online, and when the user taps "Sync now".
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/order_sync_api.dart';
import 'network_provider.dart';
import 'order_history_provider.dart';

/// Developer switch: false makes the fake server reject every order.
final fakeServerUpProvider = StateProvider<bool>((ref) => true);

final orderSyncApiProvider = Provider<OrderSyncApi>(
  (ref) => FakeOrderSyncApi(isServerUp: () => ref.read(fakeServerUpProvider)),
);

class SyncState {
  final bool isSyncing;

  const SyncState({this.isSyncing = false});
}

class SyncResult {
  final int synced;
  final int failed;
  final bool offline;

  const SyncResult({this.synced = 0, this.failed = 0, this.offline = false});
}

class SyncNotifier extends Notifier<SyncState> {
  @override
  SyncState build() {
    // Back online (or online at app start): flush the queue.
    ref.listen<AsyncValue<bool>>(isOnlineProvider, (previous, next) {
      if (next.valueOrNull == true && previous?.valueOrNull != true) {
        syncPending();
      }
    });
    return const SyncState();
  }

  Future<SyncResult> syncPending() async {
    if (state.isSyncing) return const SyncResult();

    final pending = ref.read(orderHistoryProvider).where((o) => !o.synced).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt)); // oldest first
    if (pending.isEmpty) return const SyncResult();

    if (!await ref.read(networkStatusProvider).isOnline) {
      return SyncResult(failed: pending.length, offline: true);
    }

    state = const SyncState(isSyncing: true);
    var synced = 0;
    var failed = 0;
    try {
      final api = ref.read(orderSyncApiProvider);
      for (final order in pending) {
        try {
          await api.submit(order);
          await ref.read(orderHistoryProvider.notifier).markSynced(order.id);
          synced++;
        } catch (_) {
          failed++; // stays in the queue and is retried next time
        }
      }
    } finally {
      state = const SyncState();
    }
    return SyncResult(synced: synced, failed: failed);
  }
}

final syncProvider =
    NotifierProvider<SyncNotifier, SyncState>(SyncNotifier.new);
