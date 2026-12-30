// The message shown after a manual sync, in the chosen language: green when it
// worked, red when some records failed (they stay queued), plain when there
// was nothing to send.
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/sync_service.dart';

SnackBar syncResultSnackBar(SyncRunSummary summary, AppStrings s) {
  if (summary.attempted == 0) {
    return SnackBar(content: Text(s.nothingToSync));
  }
  final note = summary.conflicts > 0 ? s.conflictsResolvedNote(summary.conflicts) : '';
  if (summary.failed > 0) {
    final error = s.errorText(summary.lastError ?? '');
    return SnackBar(
      backgroundColor: const Color(0xFFC62828),
      content: Text('${s.syncFailedSnack(summary.synced, summary.failed, error)}$note'),
    );
  }
  return SnackBar(
    backgroundColor: const Color(0xFF2E7D32),
    content: Text('${s.recordsSynced(summary.synced)}$note'),
  );
}
