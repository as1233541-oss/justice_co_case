// THE CONFLICT RULE (the same text is in the README):
//   When a household was edited on two devices and both versions meet (the server
//   holds a version that differs and that this device did not sync itself),
//   compare updatedAt. The version with the later updatedAt is kept. The other, older
//   version is never thrown away: it is saved in the conflict log.
//   - Same name and address: no conflict, nothing is logged.
//   - Exactly the same updatedAt but different content: the server version is
//     kept (the server is the shared reference) and the local one is logged.
//   - A version without updatedAt counts as the oldest.
import '../models/conflict_record.dart';
import '../models/household.dart';

class ConflictResolution {
  final ConflictWinner winner;
  final Household kept;
  final Household discarded;
  final String reason;

  const ConflictResolution({
    required this.winner,
    required this.kept,
    required this.discarded,
    required this.reason,
  });

  bool get keepsLocal => winner == ConflictWinner.local;
}

class ConflictRule {
  /// Two versions of the same household that really differ.
  static bool isConflict(Household local, Household server) =>
      local.id == server.id && !local.sameContentAs(server);

  /// Decides which version is kept. Call it only when [isConflict] is true.
  static ConflictResolution resolve({
    required Household local,
    required Household server,
  }) {
    if (local.editedAt.isAfter(server.editedAt)) {
      return ConflictResolution(
        winner: ConflictWinner.local,
        kept: local,
        discarded: server,
        reason: 'The local edit is newer than the server version',
      );
    }
    final tie = local.editedAt.isAtSameMomentAs(server.editedAt);
    return ConflictResolution(
      winner: ConflictWinner.server,
      kept: server,
      discarded: local,
      reason: tie
          ? 'Both edits have the same time; the server version is kept'
          : 'The server version is newer than the local edit',
    );
  }
}
