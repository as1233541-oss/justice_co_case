// One entry of the sync queue: a household or visit waiting to be sent.
enum SyncRecordType { household, visit }

/// pending: never tried yet. failed: the last try failed, it will be retried.
/// synced: the server accepted it.
enum SyncStatus { pending, failed, synced }

class SyncQueueItem {
  final String id; // "household:h001" or "visit:v0001"
  final int seq; // position in the queue, oldest first
  final SyncRecordType type;
  final String recordId;
  final String label; // text shown in the list
  final SyncStatus status;
  final int attempts;
  final String? lastError;
  final DateTime createdAt;
  final DateTime? lastAttemptAt;
  final DateTime? nextAttemptAt; // when the automatic retry is due
  final DateTime? syncedAt;

  /// updatedAt of the household version this device last synced. The server
  /// uses it to tell "a later edit of the version you already have" (normal)
  /// from "someone else changed it meanwhile" (a conflict).
  final DateTime? syncedVersion;

  const SyncQueueItem({
    required this.id,
    required this.seq,
    required this.type,
    required this.recordId,
    required this.label,
    required this.status,
    required this.attempts,
    required this.createdAt,
    this.lastError,
    this.lastAttemptAt,
    this.nextAttemptAt,
    this.syncedAt,
    this.syncedVersion,
  });

  static String idFor(SyncRecordType type, String recordId) =>
      '${type.name}:$recordId';

  bool get isUnsynced => status != SyncStatus.synced;

  SyncQueueItem copyWith({
    SyncStatus? status,
    int? attempts,
    String? lastError,
    bool clearError = false,
    DateTime? lastAttemptAt,
    DateTime? nextAttemptAt,
    bool clearNext = false,
    DateTime? syncedAt,
    bool clearSyncedAt = false,
    int? seq,
    String? label,
    DateTime? syncedVersion,
  }) =>
      SyncQueueItem(
        id: id,
        seq: seq ?? this.seq,
        type: type,
        recordId: recordId,
        label: label ?? this.label,
        status: status ?? this.status,
        attempts: attempts ?? this.attempts,
        lastError: clearError ? null : (lastError ?? this.lastError),
        createdAt: createdAt,
        lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
        nextAttemptAt: clearNext ? null : (nextAttemptAt ?? this.nextAttemptAt),
        syncedAt: clearSyncedAt ? null : (syncedAt ?? this.syncedAt),
        syncedVersion: syncedVersion ?? this.syncedVersion,
      );

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] == null ? null : DateTime.parse(json[key] as String);
    return SyncQueueItem(
      id: json['id'] as String,
      seq: json['seq'] as int,
      type: SyncRecordType.values.byName(json['type'] as String),
      recordId: json['recordId'] as String,
      label: json['label'] as String,
      status: SyncStatus.values.byName(json['status'] as String),
      attempts: json['attempts'] as int,
      lastError: json['lastError'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastAttemptAt: date('lastAttemptAt'),
      nextAttemptAt: date('nextAttemptAt'),
      syncedAt: date('syncedAt'),
      syncedVersion: date('syncedVersion'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'seq': seq,
        'type': type.name,
        'recordId': recordId,
        'label': label,
        'status': status.name,
        'attempts': attempts,
        'lastError': lastError,
        'createdAt': createdAt.toIso8601String(),
        'lastAttemptAt': lastAttemptAt?.toIso8601String(),
        'nextAttemptAt': nextAttemptAt?.toIso8601String(),
        'syncedAt': syncedAt?.toIso8601String(),
        'syncedVersion': syncedVersion?.toIso8601String(),
      };
}
