// Order history. It reads saved orders from Hive (through providers), so it
// works with no network. An offline banner shows when the device is offline and
// each unsynced order carries a "Pending sync" badge.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/network_provider.dart';
import '../providers/order_history_provider.dart';
import '../providers/sync_provider.dart';
import '../widgets/offline_banner.dart';
import '../widgets/order_tile.dart';

class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  Future<void> _syncNow(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref.read(syncProvider.notifier).syncPending();
    final text = result.offline
        ? 'You are offline. Orders will sync when you are back online.'
        : result.failed > 0
            ? '${result.synced} synced, ${result.failed} failed. Try again later.'
            : result.synced > 0
                ? '${result.synced} order(s) synced.'
                : 'Nothing to sync.';
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(orderHistoryProvider);
    // Assume online until connectivity_plus has answered, so the banner
    // does not flash on start-up.
    final online = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final pending = ref.watch(pendingOrdersCountProvider);
    final syncing = ref.watch(syncProvider).isSyncing;
    final serverUp = ref.watch(fakeServerUpProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order history'),
        actions: [
          // Developer tool: makes the fake server reject orders so the
          // pending badge can be seen while online.
          IconButton(
            tooltip: serverUp
                ? 'Simulate server down'
                : 'Fake server is down (tap to restore)',
            icon: Icon(serverUp ? Icons.dns_outlined : Icons.dnd_forwardslash),
            onPressed: () =>
                ref.read(fakeServerUpProvider.notifier).state = !serverUp,
          ),
        ],
      ),
      body: Column(
        children: [
          if (!online) const OfflineBanner(),
          if (pending > 0)
            _PendingBar(
              count: pending,
              syncing: syncing,
              canSync: online && !syncing,
              onSync: () => _syncNow(context, ref),
            ),
          Expanded(
            child: orders.isEmpty
                ? const _EmptyHistory()
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        OrderTile(order: orders[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PendingBar extends StatelessWidget {
  final int count;
  final bool syncing;
  final bool canSync;
  final VoidCallback onSync;

  const _PendingBar({
    required this.count,
    required this.syncing,
    required this.canSync,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFE9ECEF),
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 1
                  ? '1 order waiting to sync'
                  : '$count orders waiting to sync',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: canSync ? onSync : null,
            child: syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Sync now'),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_outlined, size: 56, color: Color(0xFF9AA5B1)),
          SizedBox(height: 12),
          Text('No orders yet',
              style: TextStyle(fontSize: 16, color: Color(0xFF6B7785))),
        ],
      ),
    );
  }
}
