// Unsynced records: what is still waiting to be sent (with attempts, last error
// and next retry), the result of the last sync, a Retry now button, and the
// records that were synced recently, each with its sync time.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/sync_queue_item.dart';
import '../providers/sync_queue_provider.dart';
import '../services/sync_service.dart';
import '../utils/date_format.dart';
import '../widgets/sync_result_snackbar.dart';

class UnsyncedRecordsScreen extends ConsumerWidget {
  const UnsyncedRecordsScreen({super.key});

  Future<void> _retry(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final summary =
        await ref.read(syncQueueProvider.notifier).syncNow(manual: true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(syncResultSnackBar(summary));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(syncQueueProvider);
    final maxAuto = ref.watch(retryPolicyProvider).maxAutoAttempts;
    final unsynced = queue.unsynced;
    final serverOnline = ref.watch(mockServerOnlineProvider);
    final recent = queue.synced.take(10).toList();
    const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.bold);

    return Scaffold(
      appBar: AppBar(title: const Text('Unsynced records')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _LastSyncCard(
            run: queue.lastRun,
            syncing: queue.isSyncing,
            canRetry: unsynced.isNotEmpty && !queue.isSyncing,
            onRetry: () => _retry(context, ref),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            color: Colors.white,
            child: SwitchListTile(
              dense: true,
              title: const Text('Mock server online'),
              subtitle: const Text('Turn off to test failed syncs and retries'),
              value: serverOnline,
              onChanged: (value) =>
                  ref.read(mockServerOnlineProvider.notifier).state = value,
            ),
          ),
          const SizedBox(height: 20),
          Text('Waiting to sync (${unsynced.length})', style: heading),
          const SizedBox(height: 8),
          if (unsynced.isEmpty)
            const Text('Everything is synced.',
                style: TextStyle(color: Color(0xFF6B7785))),
          for (final item in unsynced)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _QueueTile(item: item, autoRetriesLeft: item.attempts < maxAuto),
            ),
          const SizedBox(height: 16),
          Text('Recently synced (${recent.length})', style: heading),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            const Text('Nothing has been synced yet.',
                style: TextStyle(color: Color(0xFF6B7785))),
          for (final item in recent)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: Colors.white,
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.check_circle, color: Color(0xFF2E7D32)),
                title: Text(item.label),
                subtitle: Text(
                  'Synced ${item.syncedAt == null ? '' : formatDateTime(item.syncedAt!)}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LastSyncCard extends StatelessWidget {
  final SyncRunSummary? run;
  final bool syncing;
  final bool canRetry;
  final VoidCallback onRetry;

  const _LastSyncCard({
    required this.run,
    required this.syncing,
    required this.canRetry,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final run = this.run;
    final String title;
    final String detail;
    if (run == null) {
      title = 'No sync attempt yet';
      detail = 'Records are sent automatically; you can also press Retry now.';
    } else {
      title = 'Last sync: ${formatDateTime(run.finishedAt)}';
      detail = run.failed > 0
          ? '${run.synced} synced, ${run.failed} failed (${run.lastError ?? 'error'})'
          : '${run.synced} synced, no errors${run.conflicts > 0 ? ', ${run.conflicts} conflict(s) resolved' : ''}';
    }

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(detail,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF6B7785))),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: canRetry ? onRetry : null,
              child: syncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Retry now'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueTile extends StatelessWidget {
  final SyncQueueItem item;
  final bool autoRetriesLeft;

  const _QueueTile({required this.item, required this.autoRetriesLeft});

  @override
  Widget build(BuildContext context) {
    final failed = item.status == SyncStatus.failed;
    final color = failed ? const Color(0xFFC62828) : const Color(0xFFEF6C00);
    final background = failed ? const Color(0xFFFDECEC) : const Color(0xFFFFF0E0);

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  item.type == SyncRecordType.household
                      ? Icons.home_work_outlined
                      : Icons.directions_walk,
                  size: 20,
                  color: const Color(0xFF495057),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(item.label,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    failed ? 'Failed' : 'Pending',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Queued ${formatDateTime(item.createdAt)}  |  Attempts: ${item.attempts}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
            ),
            if (item.lastError != null)
              Text('Last error: ${item.lastError}',
                  style: TextStyle(fontSize: 12, color: color)),
            if (failed && autoRetriesLeft && item.nextAttemptAt != null)
              Text(
                'Next automatic retry: ${formatDateTime(item.nextAttemptAt!)}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
              ),
            if (failed && !autoRetriesLeft)
              const Text(
                'Automatic retries used up. Press Retry now.',
                style: TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
              ),
          ],
        ),
      ),
    );
  }
}
