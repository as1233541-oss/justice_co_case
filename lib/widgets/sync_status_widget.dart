// Grey banner under the dashboard cards: shows how many records are waiting
// to upload and offers a "Retry Sync" button (a mock sync for now).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/sync_status_provider.dart';

class SyncStatusWidget extends ConsumerWidget {
  const SyncStatusWidget({super.key});

  Future<void> _retry(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final moved = await ref.read(syncStatusProvider.notifier).retrySync();
      final text = moved == 1
          ? 'Sync complete: 1 record uploaded.'
          : 'Sync complete: $moved records uploaded.';
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          backgroundColor: const Color(0xFF2E7D32),
          content: Text(text),
        ));
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          backgroundColor: Color(0xFFC62828),
          content: Text('Sync failed. Please try again.'),
        ));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    final canRetry = status.pendingCount > 0 && !status.isSyncing;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE9ECEF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_upload_outlined, color: Color(0xFF495057)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pending uploads: ${status.pendingCount}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1C2733),
                  ),
                ),
                if (status.syncedCount > 0)
                  Text(
                    'Synced so far: ${status.syncedCount}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7785),
                    ),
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
            child: status.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Retry Sync'),
          ),
        ],
      ),
    );
  }
}
