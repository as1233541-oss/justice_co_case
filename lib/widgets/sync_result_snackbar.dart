// The message shown after a manual sync: green when it worked, red when some
// records failed (they stay queued), plain when there was nothing to send.
import 'package:flutter/material.dart';

import '../services/sync_service.dart';

SnackBar syncResultSnackBar(SyncRunSummary summary) {
  if (summary.attempted == 0) {
    return const SnackBar(content: Text('Nothing to sync.'));
  }
  final conflictNote = summary.conflicts > 0
      ? ' ${summary.conflicts} conflict(s) resolved: the newer edit was kept and '
          'the older version was saved in the conflict log.'
      : '';
  if (summary.failed > 0) {
    return SnackBar(
      backgroundColor: const Color(0xFFC62828),
      content: Text(
        '${summary.synced} synced, ${summary.failed} failed: '
        '${summary.lastError ?? 'unknown error'}. Failed records stay queued.$conflictNote',
      ),
    );
  }
  return SnackBar(
    backgroundColor: const Color(0xFF2E7D32),
    content: Text(
      '${summary.synced == 1 ? '1 record synced.' : '${summary.synced} records synced.'}$conflictNote',
    ),
  );
}
