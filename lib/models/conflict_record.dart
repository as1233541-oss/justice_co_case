// One resolved conflict in the conflict log: both versions of the household
// are kept here, the winner and the older version that lost.
import 'household.dart';

enum ConflictWinner { local, server }

class ConflictRecord {
  final String id;
  final String householdId;
  final Household kept; // the newer edit, now the household's value
  final Household discarded; // the older edit, saved here so nothing is lost
  final ConflictWinner winner;
  final String reason;
  final DateTime resolvedAt;
  final bool dismissed; // the notice was closed; the log entry stays

  const ConflictRecord({
    required this.id,
    required this.householdId,
    required this.kept,
    required this.discarded,
    required this.winner,
    required this.reason,
    required this.resolvedAt,
    this.dismissed = false,
  });

  ConflictRecord copyWith({bool? dismissed}) => ConflictRecord(
        id: id,
        householdId: householdId,
        kept: kept,
        discarded: discarded,
        winner: winner,
        reason: reason,
        resolvedAt: resolvedAt,
        dismissed: dismissed ?? this.dismissed,
      );

  factory ConflictRecord.fromJson(Map<String, dynamic> json) => ConflictRecord(
        id: json['id'] as String,
        householdId: json['householdId'] as String,
        kept: Household.fromJson(json['kept'] as Map<String, dynamic>),
        discarded: Household.fromJson(json['discarded'] as Map<String, dynamic>),
        winner: ConflictWinner.values.byName(json['winner'] as String),
        reason: json['reason'] as String,
        resolvedAt: DateTime.parse(json['resolvedAt'] as String),
        dismissed: json['dismissed'] as bool,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'householdId': householdId,
        'kept': kept.toJson(),
        'discarded': discarded.toJson(),
        'winner': winner.name,
        'reason': reason,
        'resolvedAt': resolvedAt.toIso8601String(),
        'dismissed': dismissed,
      };
}
