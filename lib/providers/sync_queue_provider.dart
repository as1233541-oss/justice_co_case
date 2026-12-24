// Providers for the sync queue. syncQueueProvider listens to the household and
// visit lists, so saving a record anywhere in the app queues it automatically.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../data/sync_api.dart';
import '../models/household.dart';
import '../models/retry_policy.dart';
import '../models/sync_queue_item.dart';
import '../models/visit.dart';
import '../repositories/sync_queue_repository.dart';
import '../services/sync_service.dart';
import 'case_list_provider.dart' show clockProvider;
import 'household_provider.dart';
import 'visit_provider.dart';

/// main() opens the box and supplies it here (tests supply a temporary box).
final syncQueueBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('syncQueueBoxProvider must be overridden'),
);

final syncQueueRepositoryProvider = Provider<SyncQueueRepository>(
  (ref) => SyncQueueRepository(ref.watch(syncQueueBoxProvider)),
);

/// The endpoint. Tests replace it with a FakeSyncApi.
final syncApiProvider = Provider<SyncApi>((ref) => HttpSyncApi());

final retryPolicyProvider = Provider<RetryPolicy>((ref) => const RetryPolicy());

/// false in tests that must not start timers.
final syncAutoRetryProvider = Provider<bool>((ref) => true);

final syncQueueProvider =
    StateNotifierProvider<SyncQueueNotifier, SyncQueueState>((ref) {
  final households = ref.read(householdRepositoryProvider);
  final visits = ref.read(visitRepositoryProvider);

  final notifier = SyncQueueNotifier(
    repository: ref.watch(syncQueueRepositoryProvider),
    api: ref.watch(syncApiProvider),
    policy: ref.watch(retryPolicyProvider),
    clock: ref.watch(clockProvider),
    autoRetry: ref.watch(syncAutoRetryProvider),
    loadRecord: (type, id) => switch (type) {
      SyncRecordType.household => households.getById(id)?.toJson(),
      SyncRecordType.visit => visits.getById(id)?.toJson(),
    },
    // Every household needs syncing once; only visits not yet marked synced do.
    recordIdsNeedingSync: (type) => switch (type) {
      SyncRecordType.household => households.getAll().map((h) => h.id).toList(),
      SyncRecordType.visit =>
        visits.getAll().where((v) => !v.synced).map((v) => v.id).toList(),
    },
    onRecordSynced: (type, id) async {
      if (type == SyncRecordType.visit) {
        await ref.read(visitProvider.notifier).markSynced(id);
      }
    },
  );

  ref.listen<List<Household>>(householdProvider, (previous, next) {
    notifier.onRecordsChanged(
      SyncRecordType.household,
      (previous ?? const <Household>[]).map((h) => h.id),
      next.map((h) => h.id),
    );
  });
  ref.listen<List<Visit>>(visitProvider, (previous, next) {
    notifier.onRecordsChanged(
      SyncRecordType.visit,
      (previous ?? const <Visit>[]).where((v) => !v.synced).map((v) => v.id),
      next.where((v) => !v.synced).map((v) => v.id),
    );
  });

  return notifier;
});
