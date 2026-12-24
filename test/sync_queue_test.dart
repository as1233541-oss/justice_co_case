// Unit tests for the sync queue: order, retry with backoff, and failure handling.
// Households and visits are generated-style sample records saved in a real Hive
// box in a temporary folder; the "server" is FakeSyncApi.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/data/fake_sync_api.dart';
import 'package:supervisor_dashboard/models/household.dart';
import 'package:supervisor_dashboard/models/retry_policy.dart';
import 'package:supervisor_dashboard/models/sync_queue_item.dart';
import 'package:supervisor_dashboard/models/visit.dart';
import 'package:supervisor_dashboard/providers/case_list_provider.dart'
    show clockProvider;
import 'package:supervisor_dashboard/providers/household_provider.dart';
import 'package:supervisor_dashboard/providers/sync_queue_provider.dart';
import 'package:supervisor_dashboard/providers/visit_provider.dart';

Household household(String id) =>
    Household(id: id, name: 'Family $id', address: '1 Test Street');

Visit visit(String id, String householdId, {bool synced = false}) => Visit(
      id: id,
      householdId: householdId,
      visitedAt: DateTime(2026, 12, 22, 9),
      synced: synced,
    );

void main() {
  late Directory tempDir;
  late Box<String> householdBox;
  late Box<String> visitBox;
  late Box<String> queueBox;
  late FakeSyncApi api;
  late DateTime now;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_sync_queue_test');
    Hive.init(tempDir.path);
    householdBox = await Hive.openBox<String>('households');
    visitBox = await Hive.openBox<String>('visits');
    queueBox = await Hive.openBox<String>('sync_queue');
    api = FakeSyncApi();
    now = DateTime(2026, 12, 22, 10, 0, 0);
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50)); // let writes finish
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  /// The clock is controlled by the test: change `now` to move time forward.
  ProviderContainer makeContainer({
    RetryPolicy policy = const RetryPolicy(),
    bool autoRetry = false,
    DateTime Function()? clock,
  }) {
    final container = ProviderContainer(overrides: [
      householdBoxProvider.overrideWithValue(householdBox),
      visitBoxProvider.overrideWithValue(visitBox),
      syncQueueBoxProvider.overrideWithValue(queueBox),
      syncApiProvider.overrideWithValue(api),
      retryPolicyProvider.overrideWithValue(policy),
      syncAutoRetryProvider.overrideWithValue(autoRetry),
      clockProvider.overrideWithValue(clock ?? () => now),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

  Future<void> waitUntil(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) fail('Timed out waiting for the queue');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  List<String> unsyncedIds(ProviderContainer c) =>
      c.read(syncQueueProvider).unsynced.map((i) => i.recordId).toList();

  group('saving adds records to the queue as pending', () {
    test('a saved household is queued as pending', () async {
      final c = makeContainer();
      c.read(syncQueueProvider);

      await c.read(householdProvider.notifier).add(household('h1'));

      final items = c.read(syncQueueProvider).items;
      expect(items.length, 1);
      expect(items.single.type, SyncRecordType.household);
      expect(items.single.recordId, 'h1');
      expect(items.single.status, SyncStatus.pending);
      expect(items.single.attempts, 0);
      expect(items.single.label, 'Family h1');
    });

    test('a saved visit is queued as pending', () async {
      final c = makeContainer();
      c.read(syncQueueProvider);

      await c.read(visitProvider.notifier).add(visit('v1', 'h1'));

      final item = c.read(syncQueueProvider).items.single;
      expect(item.type, SyncRecordType.visit);
      expect(item.status, SyncStatus.pending);
    });

    test('a visit that is already marked synced is not queued', () async {
      final c = makeContainer();
      c.read(syncQueueProvider);

      await c.read(visitProvider.notifier).add(visit('v1', 'h1', synced: true));

      expect(c.read(syncQueueProvider).items, isEmpty);
    });

    test('records saved before the queue existed are queued at start-up', () async {
      final before = makeContainer(); // the queue provider is never read here
      await before.read(householdProvider.notifier).addAll([household('h1'), household('h2')]);
      await before.read(visitProvider.notifier).addAll([visit('v1', 'h1')]);

      final after = makeContainer();
      expect(unsyncedIds(after), ['h1', 'h2', 'v1']);
      expect(after.read(syncQueueProvider).items.every((i) => i.status == SyncStatus.pending), isTrue);
    });

    test('deleting an unsynced household removes it from the queue', () async {
      final c = makeContainer();
      c.read(syncQueueProvider);
      await c.read(householdProvider.notifier).add(household('h1'));

      await c.read(householdProvider.notifier).remove('h1');

      expect(c.read(syncQueueProvider).items, isEmpty);
    });
  });

  group('queue order', () {
    test('records are queued in the order they were saved', () async {
      final c = makeContainer();
      c.read(syncQueueProvider);

      await c.read(householdProvider.notifier).add(household('h1'));
      await c.read(householdProvider.notifier).add(household('h2'));
      await c.read(visitProvider.notifier).add(visit('v1', 'h1'));
      await c.read(householdProvider.notifier).add(household('h3'));

      expect(unsyncedIds(c), ['h1', 'h2', 'v1', 'h3']);
    });

    test('records are sent in that order and marked synced with a timestamp', () async {
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('h1'));
      await c.read(householdProvider.notifier).add(household('h2'));
      await c.read(visitProvider.notifier).add(visit('v1', 'h1'));

      final summary = await queue.syncNow(manual: true);

      expect(api.uploaded, ['household:h1', 'household:h2', 'visit:v1']);
      expect(summary.synced, 3);
      expect(summary.failed, 0);
      final state = c.read(syncQueueProvider);
      expect(state.unsynced, isEmpty);
      expect(state.synced.length, 3);
      expect(state.synced.every((i) => i.syncedAt == now), isTrue);
      expect(state.lastRun!.synced, 3);
      expect(c.read(visitProvider).single.synced, isTrue); // the visit itself is flagged too
    });
  });

  group('failure handling', () {
    test('a failed send keeps the record queued with its error and next retry time',
        () async {
      api.online = false;
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('h1'));

      final summary = await queue.syncNow();

      final item = c.read(syncQueueProvider).items.single;
      expect(item.status, SyncStatus.failed);
      expect(item.attempts, 1);
      expect(item.lastError, 'No internet connection');
      expect(item.nextAttemptAt, now.add(const Duration(seconds: 2)));
      expect(summary.failed, 1);
      expect(c.read(syncQueueProvider).lastRun!.lastError, 'No internet connection');
    });

    test('the queue survives a restart', () async {
      api.online = false;
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('h1'));
      await queue.syncNow();
      await settle(); // let the saves reach Hive

      final restarted = makeContainer();
      final item = restarted.read(syncQueueProvider).items.single;
      expect(restarted.read(syncQueueProvider).items.length, 1);
      expect(item.status, SyncStatus.failed);
      expect(item.attempts, 1);
      expect(item.lastError, 'No internet connection');
    });

    test('a dead network stops the run, so the other records are not tried', () async {
      api.online = false;
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      for (final id in ['h1', 'h2', 'h3']) {
        await c.read(householdProvider.notifier).add(household(id));
      }

      final summary = await queue.syncNow(manual: true);

      expect(summary.attempted, 1);
      final items = c.read(syncQueueProvider).unsynced;
      expect(items.map((i) => i.attempts).toList(), [1, 0, 0]);
      expect(items.map((i) => i.status).toList(),
          [SyncStatus.failed, SyncStatus.pending, SyncStatus.pending]);
    });

    test('a record the server rejects does not block the others', () async {
      api.rejectIds.add('h2');
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      for (final id in ['h1', 'h2', 'h3']) {
        await c.read(householdProvider.notifier).add(household(id));
      }

      final summary = await queue.syncNow(manual: true);

      expect(api.uploaded, ['household:h1', 'household:h3']);
      expect(summary.synced, 2);
      expect(summary.failed, 1);
      final state = c.read(syncQueueProvider);
      expect(state.unsynced.single.recordId, 'h2');
      expect(state.unsynced.single.lastError, 'Rejected by server');
    });

    test('only one sync run happens at a time', () async {
      api.latency = const Duration(milliseconds: 30);
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('h1'));

      final results = await Future.wait([
        queue.syncNow(manual: true),
        queue.syncNow(manual: true),
      ]);

      expect(results[0].attempted, 1);
      expect(results[1].attempted, 0);
      expect(api.uploaded, ['household:h1']);
    });
  });

  group('retry with backoff', () {
    test('the wait doubles after each failure and is capped', () {
      const policy = RetryPolicy();
      expect(
        [for (var n = 1; n <= 6; n++) policy.delayFor(n).inSeconds],
        [2, 4, 8, 16, 30, 30],
      );
    });

    test('an automatic run skips a record until its retry time has come', () async {
      api.online = false;
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('h1'));
      await queue.syncNow(); // fails, next retry in 2 seconds
      api.online = true;

      now = now.add(const Duration(seconds: 1));
      var summary = await queue.syncNow();
      expect(summary.attempted, 0);
      expect(c.read(syncQueueProvider).unsynced.single.status, SyncStatus.failed);

      now = now.add(const Duration(seconds: 1)); // 2 seconds after the failure
      summary = await queue.syncNow();
      expect(summary.synced, 1);
      expect(c.read(syncQueueProvider).unsynced, isEmpty);
    });

    test('the Retry button ignores the wait', () async {
      api.online = false;
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('h1'));
      await queue.syncNow();
      api.online = true; // the clock has not moved

      final summary = await queue.syncNow(manual: true);

      expect(summary.synced, 1);
      final item = c.read(syncQueueProvider).synced.single;
      expect(item.attempts, 2);
      expect(item.lastError, isNull);
    });

    test('after the maximum automatic attempts only the Retry button tries again',
        () async {
      api.online = false;
      final c = makeContainer(policy: const RetryPolicy(maxAutoAttempts: 2));
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('h1'));

      await queue.syncNow(); // attempt 1
      now = now.add(const Duration(seconds: 10));
      await queue.syncNow(); // attempt 2
      now = now.add(const Duration(hours: 1));
      api.online = true;

      final automatic = await queue.syncNow();
      expect(automatic.attempted, 0);
      expect(c.read(syncQueueProvider).unsynced.single.attempts, 2);

      final manual = await queue.syncNow(manual: true);
      expect(manual.synced, 1);
    });

    test('a timer retries a failed record by itself and it ends up synced', () async {
      api.online = false;
      final c = makeContainer(
        policy: const RetryPolicy(
          baseDelay: Duration(milliseconds: 30),
          maxDelay: Duration(milliseconds: 100),
          debounce: Duration(milliseconds: 10),
        ),
        autoRetry: true,
        clock: DateTime.now,
      );
      c.read(syncQueueProvider);

      await c.read(householdProvider.notifier).add(household('h1'));
      await waitUntil(() => c.read(syncQueueProvider).items.any((i) => i.attempts >= 1));
      expect(c.read(syncQueueProvider).unsynced.single.status, SyncStatus.failed);

      api.online = true;
      await waitUntil(() => c.read(syncQueueProvider).unsynced.isEmpty);

      expect(api.uploaded, ['household:h1']);
    });
  });
}
