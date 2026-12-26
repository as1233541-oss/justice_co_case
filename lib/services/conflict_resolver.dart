// Applies the conflict rule: logs the older version, and if the server's
// version is the newer one, writes it into the household list.
import '../models/conflict_record.dart';
import '../models/household.dart';
import 'conflict_rule.dart';

class ConflictResolver {
  final DateTime Function() _clock;
  final Future<void> Function(Household) _adoptVersion;
  final Future<void> Function(ConflictRecord) _saveConflict;

  const ConflictResolver({
    required DateTime Function() clock,
    required Future<void> Function(Household) adoptVersion,
    required Future<void> Function(ConflictRecord) saveConflict,
  })  : _clock = clock,
        _adoptVersion = adoptVersion,
        _saveConflict = saveConflict;

  /// Returns the log entry, or null when the two versions have the same content.
  Future<ConflictRecord?> resolve({
    required Household local,
    required Household server,
  }) async {
    if (!ConflictRule.isConflict(local, server)) return null;

    final resolution = ConflictRule.resolve(local: local, server: server);
    final now = _clock();
    final record = ConflictRecord(
      id: 'c${now.microsecondsSinceEpoch}-${local.id}',
      householdId: local.id,
      kept: resolution.kept,
      discarded: resolution.discarded,
      winner: resolution.winner,
      reason: resolution.reason,
      resolvedAt: now,
    );

    // Log first: whatever happens next, the older version is already saved.
    await _saveConflict(record);
    if (!resolution.keepsLocal) await _adoptVersion(resolution.kept);
    return record;
  }
}
