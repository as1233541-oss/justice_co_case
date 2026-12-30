// Grey banner under the dashboard cards: how many records wait to sync, a
// "Retry Sync" button, and a tap target that opens the unsynced records list.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../providers/sync_queue_provider.dart';
import '../screens/unsynced_records_screen.dart';
import 'sync_result_snackbar.dart';

class SyncStatusWidget extends ConsumerWidget {
  const SyncStatusWidget({super.key});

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
    final count = queue.unsyncedCount;
    final canRetry = count > 0 && !queue.isSyncing;

    return Material(
      color: const Color(0xFFE9ECEF),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const UnsyncedRecordsScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.cloud_upload_outlined, color: Color(0xFF495057)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.pendingUploads(count),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1C2733),
                      ),
                    ),
                    Text(
                      s.tapToSeeList,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: canRetry ? () => _retry(context, ref) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                ),
                child: queue.isSyncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(s.retrySync),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
