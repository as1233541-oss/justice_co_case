// Unsynced records: what is still waiting to be sent (with attempts, last error
// and next retry), the result of the last sync, a Retry now button, and the
// records that were synced recently, each with its sync time. Text is localised
// and the layout flips to right-to-left in Urdu.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/sync_queue_item.dart';
import '../providers/sync_queue_provider.dart';
import '../services/sync_service.dart';
import '../widgets/sync_result_snackbar.dart';

String _labelOf(AppStrings s, SyncQueueItem item) =>
    item.type == SyncRecordType.visit ? s.visitOnDate(item.label) : item.label;

class UnsyncedRecordsScreen extends ConsumerWidget {
  const UnsyncedRecordsScreen({super.key});

  Future<void> _retry(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final s = AppStrings.of(context);
    final summary =
        await ref.read(syncQueueProvider.notifier).syncNow(manual: true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(syncResultSnackBar(summary, s));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final queue = ref.watch(syncQueueProvider);
    final maxAuto = ref.watch(retryPolicyProvider).maxAutoAttempts;
    final unsynced = queue.unsynced;
    final serverOnline = ref.watch(mockServerOnlineProvider);
    final recent = queue.synced.take(10).toList();
    const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.bold);

    return Scaffold(
      appBar: AppBar(title: Text(s.unsyncedTitle)),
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
              title: Text(s.mockServerOnline),
              subtitle: Text(s.mockServerHint),
              value: serverOnline,
              onChanged: (value) =>
                  ref.read(mockServerOnlineProvider.notifier).state = value,
            ),
          ),
          const SizedBox(height: 20),
          Text(s.waitingToSync(unsynced.length), style: heading),
          const SizedBox(height: 8),
          if (unsynced.isEmpty)
            Text(s.everythingSynced, style: const TextStyle(color: Color(0xFF6B7785))),
          for (final item in unsynced)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _QueueTile(item: item, autoRetriesLeft: item.attempts < maxAuto),
            ),
          const SizedBox(height: 16),
          Text(s.recentlySynced(recent.length), style: heading),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            Text(s.nothingSyncedYet, style: const TextStyle(color: Color(0xFF6B7785))),
          for (final item in recent)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: Colors.white,
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.check_circle, color: Color(0xFF2E7D32)),
                title: Text(_labelOf(s, item)),
                subtitle: Text(
                  s.syncedOn(item.syncedAt == null ? '' : s.formatDateTime(item.syncedAt!)),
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
    final s = AppStrings.of(context);
    final run = this.run;
    final String title;
    final String detail;
    if (run == null) {
      title = s.noSyncYet;
      detail = s.syncHint;
    } else {
      title = s.lastSync(s.formatDateTime(run.finishedAt));
      detail = run.failed > 0
          ? s.syncFailedSummary(run.synced, run.failed, s.errorText(run.lastError ?? ''))
          : s.syncOkSummary(run.synced, run.conflicts);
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
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(detail,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785))),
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
                  : Text(s.retryNow),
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
    final s = AppStrings.of(context);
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
                  child: Text(_labelOf(s, item),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    failed ? s.statusFailed : s.statusPending,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.queuedAttempts(s.formatDateTime(item.createdAt), item.attempts),
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
            ),
            if (item.lastError != null)
              Text(s.lastErrorLabel(s.errorText(item.lastError!)),
                  style: TextStyle(fontSize: 12, color: color)),
            if (failed && autoRetriesLeft && item.nextAttemptAt != null)
              Text(
                s.nextRetry(s.formatDateTime(item.nextAttemptAt!)),
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
              ),
            if (failed && !autoRetriesLeft)
              Text(
                s.retriesUsedUp,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
              ),
          ],
        ),
      ),
    );
  }
}
