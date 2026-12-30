// The sync service: owns the queue, sends records to the endpoint, and updates
// each item's status. A failed record is never dropped: it stays in the queue
// with its error and the time of the next retry.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sync_api.dart';
import '../models/retry_policy.dart';
import '../models/sync_queue_item.dart';
import '../repositories/sync_queue_repository.dart';

/// What the last sync run did (shown on the unsynced records screen).
class SyncRunSummary {
  final DateTime finishedAt;
  final int attempted;
  final int synced;
  final int failed;
  final int conflicts; // households where the conflict rule had to decide
  final String? lastError;

  const SyncRunSummary({
    required this.finishedAt,
    required this.attempted,
    required this.synced,
    required this.failed,
    this.conflicts = 0,
    this.lastError,
  });
}

class SyncQueueState {
  final List<SyncQueueItem> items;
  final bool isSyncing;
  final SyncRunSummary? lastRun;

  const SyncQueueState({
    this.items = const [],
    this.isSyncing = false,
    this.lastRun,
  });

  /// Pending and failed items, oldest first (the order they will be sent).
  List<SyncQueueItem> get unsynced =>
      items.where((i) => i.isUnsynced).toList()..sort((a, b) => a.seq.compareTo(b.seq));

  /// Synced items, most recent first.
  List<SyncQueueItem> get synced => items.where((i) => !i.isUnsynced).toList()
    ..sort((a, b) => (b.syncedAt ?? b.createdAt).compareTo(a.syncedAt ?? a.createdAt));

  int get unsyncedCount => items.where((i) => i.isUnsynced).length;

  SyncQueueState copyWith({
    List<SyncQueueItem>? items,
    bool? isSyncing,
    SyncRunSummary? lastRun,
  }) =>
      SyncQueueState(
        items: items ?? this.items,
        isSyncing: isSyncing ?? this.isSyncing,
        lastRun: lastRun ?? this.lastRun,
      );
}

class SyncQueueNotifier extends StateNotifier<SyncQueueState> {
  final SyncQueueRepository _repository;
  final SyncApi _api;
  final RetryPolicy _policy;
  final DateTime Function() _clock;
  final bool _autoRetry;
  final Map<String, dynamic>? Function(SyncRecordType, String) _loadRecord;
  final List<String> Function(SyncRecordType) _recordIdsNeedingSync;
  final Future<void> Function(SyncRecordType, String) _onRecordSynced;
  final Future<bool> Function(
    SyncRecordType,
    Map<String, dynamic>,
    Map<String, dynamic>,
  ) _resolveConflict;
  Timer? _timer;
  int _nextSeq = 1;

  SyncQueueNotifier({
    required SyncQueueRepository repository,
    required SyncApi api,
    required RetryPolicy policy,
    required DateTime Function() clock,
    required bool autoRetry,
    required Map<String, dynamic>? Function(SyncRecordType, String) loadRecord,
    required List<String> Function(SyncRecordType) recordIdsNeedingSync,
    required Future<void> Function(SyncRecordType, String) onRecordSynced,
    required Future<bool> Function(
      SyncRecordType,
      Map<String, dynamic>,
      Map<String, dynamic>,
    ) resolveConflict,
  })  : _repository = repository,
        _api = api,
        _policy = policy,
        _clock = clock,
        _autoRetry = autoRetry,
        _loadRecord = loadRecord,
        _recordIdsNeedingSync = recordIdsNeedingSync,
        _onRecordSynced = onRecordSynced,
        _resolveConflict = resolveConflict,
        super(SyncQueueState(items: repository.getAll())) {
    _nextSeq = state.items.fold<int>(0, (max, i) => math.max(max, i.seq)) + 1;
    _reconcile();
    _scheduleNext();
  }

  // ---- queue changes ------------------------------------------------------

  /// At start-up: queue every record that is not in the queue yet (households
  /// first, then visits) and drop unsynced items whose record is gone.
  void _reconcile() {
    for (final type in SyncRecordType.values) {
      final needing = _recordIdsNeedingSync(type);
      for (final recordId in needing) {
        if (_find(type, recordId) == null) _enqueue(type, recordId);
      }
      final needingSet = needing.toSet();
      final stale = state.items
          .where((i) => i.type == type && i.isUnsynced && !needingSet.contains(i.recordId))
          .toList();
      for (final item in stale) {
        _remove(item);
      }
    }
  }

  /// Called when the list of households (or of unsynced visits) changes:
  /// new ids are queued as pending, removed ids leave the queue.
  void onRecordsChanged(
    SyncRecordType type,
    Iterable<String> previous,
    Iterable<String> next,
  ) {
    final previousSet = previous.toSet();
    final nextSet = next.toSet();
    var changed = false;

    for (final recordId in next) {
      if (!previousSet.contains(recordId) && _find(type, recordId) == null) {
        _enqueue(type, recordId);
        changed = true;
      }
    }
    for (final recordId in previousSet.difference(nextSet)) {
      final item = _find(type, recordId);
      if (item != null && item.isUnsynced) {
        _remove(item);
        changed = true;
      }
    }
    if (changed) _scheduleNext();
  }

  /// A record that was edited after it was saved: send it (again).
  void markEdited(SyncRecordType type, String recordId) {
    final existing = _find(type, recordId);
    if (existing == null) {
      _enqueue(type, recordId);
    } else if (!existing.isUnsynced) {
      _replace(existing.copyWith(
        status: SyncStatus.pending,
        attempts: 0,
        clearError: true,
        clearNext: true,
        clearSyncedAt: true,
        seq: _nextSeq++,
        label: _labelFor(type, recordId),
      ));
    } else {
      // Still waiting: the newest version of the record is what will be sent.
      _replace(existing.copyWith(label: _labelFor(type, recordId)));
    }
    _scheduleNext();
  }

  SyncQueueItem? _find(SyncRecordType type, String recordId) {
    final id = SyncQueueItem.idFor(type, recordId);
    for (final item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void _enqueue(SyncRecordType type, String recordId) {
    final item = SyncQueueItem(
      id: SyncQueueItem.idFor(type, recordId),
      seq: _nextSeq++,
      type: type,
      recordId: recordId,
      label: _labelFor(type, recordId),
      status: SyncStatus.pending,
      attempts: 0,
      createdAt: _clock(),
    );
    state = state.copyWith(items: [...state.items, item]);
    _persist(item);
  }

  void _replace(SyncQueueItem item) {
    if (!mounted) return;
    state = state.copyWith(
      items: [for (final i in state.items) i.id == item.id ? item : i],
    );
    _persist(item);
  }

  void _remove(SyncQueueItem item) {
    if (!mounted) return;
    state = state.copyWith(items: state.items.where((i) => i.id != item.id).toList());
    unawaited(_safely(() => _repository.delete(item.id)));
  }

  String _labelFor(SyncRecordType type, String recordId) {
    final record = _loadRecord(type, recordId);
    if (record == null) return '${type.name} $recordId';
    if (type == SyncRecordType.household) return record['name'] as String;
    final when = (record['visitedAt'] as String).substring(0, 10);
    return when; // the screens add the words ("Visit on ...") in the chosen language
  }

  // A failed write is not fatal: the next start-up queues the record again.
  void _persist(SyncQueueItem item) =>
      unawaited(_safely(() => _repository.save(item)));

  Future<void> _safely(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {}
  }

  // ---- syncing ------------------------------------------------------------

  DateTime? _updatedAtOf(Map<String, dynamic> record) {
    final value = record['updatedAt'];
    return value is String ? DateTime.tryParse(value) : null;
  }

  bool _isDue(SyncQueueItem item, DateTime now) =>
      item.nextAttemptAt == null || !item.nextAttemptAt!.isAfter(now);

  /// Sends the queued records, oldest first. The automatic run only tries items
  /// whose retry time has come (and that have attempts left); [manual] = true
  /// (the Retry button) tries every unsynced item now.
  Future<SyncRunSummary> syncNow({bool manual = false}) async {
    final startedAt = _clock();
    SyncRunSummary nothing() => SyncRunSummary(
        finishedAt: startedAt, attempted: 0, synced: 0, failed: 0);

    if (state.isSyncing) return nothing(); // one run at a time

    final toSend = state.unsynced
        .where((i) =>
            manual || (i.attempts < _policy.maxAutoAttempts && _isDue(i, startedAt)))
        .toList();
    if (toSend.isEmpty) {
      _scheduleNext();
      return nothing();
    }

    state = state.copyWith(isSyncing: true);
    var attempted = 0;
    var syncedCount = 0;
    var failedCount = 0;
    var conflictCount = 0;
    String? lastError;

    try {
      for (final queued in toSend) {
        if (!mounted) break;
        final item = _find(queued.type, queued.recordId);
        if (item == null || !item.isUnsynced) continue;

        final record = _loadRecord(item.type, item.recordId);
        if (record == null) {
          _remove(item); // the record was deleted meanwhile
          continue;
        }

        attempted++;
        Object? failure;
        SyncUploadResult? result;
        try {
          result = await _api.upload(
            item.type,
            record,
            baseUpdatedAt: item.syncedVersion,
          );
        } catch (error) {
          failure = error;
        }

        // The server already held a different version of this household:
        // apply the conflict rule (newer edit kept, older one logged).
        var hadConflict = false;
        final serverVersion = result?.serverVersion;
        if (failure == null &&
            item.type == SyncRecordType.household &&
            serverVersion != null) {
          try {
            hadConflict = await _resolveConflict(item.type, record, serverVersion);
          } catch (error) {
            failure = SyncFailure('Could not save the conflict: $error');
          }
        }

        if (failure == null) {
          final done = _clock();
          _replace(item.copyWith(
            status: SyncStatus.synced,
            attempts: item.attempts + 1,
            lastAttemptAt: done,
            syncedAt: done,
            clearError: true,
            clearNext: true,
            // the version the server now holds: ours if it took it, else its own
            syncedVersion: _updatedAtOf(
              result!.isAccepted ? record : (serverVersion ?? record),
            ),
          ));
          syncedCount++;
          if (hadConflict) conflictCount++;
          try {
            await _onRecordSynced(item.type, item.recordId);
          } catch (_) {}
        } else {
          final at = _clock();
          final attempts = item.attempts + 1;
          final message =
              failure is SyncFailure ? failure.message : 'Unexpected error: $failure';
          _replace(item.copyWith(
            status: SyncStatus.failed,
            attempts: attempts,
            lastError: message,
            lastAttemptAt: at,
            nextAttemptAt: at.add(_policy.delayFor(attempts)),
          ));
          failedCount++;
          lastError = message;
          // A dead network will fail every record: stop and try the rest later.
          if (failure is SyncFailure && failure.isConnectionProblem) break;
        }
      }
    } finally {
      if (mounted) state = state.copyWith(isSyncing: false);
    }

    final summary = SyncRunSummary(
      finishedAt: _clock(),
      attempted: attempted,
      synced: syncedCount,
      failed: failedCount,
      conflicts: conflictCount,
      lastError: lastError,
    );
    if (mounted) {
      if (attempted > 0) state = state.copyWith(lastRun: summary);
      _scheduleNext();
    }
    return summary;
  }

  /// Sets one timer for the earliest retry that is due.
  void _scheduleNext() {
    _timer?.cancel();
    _timer = null;
    if (!_autoRetry || !mounted) return;

    final now = _clock();
    DateTime? earliest;
    for (final item in state.items) {
      if (!item.isUnsynced || item.attempts >= _policy.maxAutoAttempts) continue;
      final due = item.nextAttemptAt ?? now;
      if (earliest == null || due.isBefore(earliest)) earliest = due;
    }
    if (earliest == null) return;

    var delay = earliest.difference(now);
    if (delay < _policy.debounce) delay = _policy.debounce;
    _timer = Timer(delay, () => unawaited(syncNow()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
