// Unit tests for the conflict rule, the conflict log and the sync that applies
// them. Households are generated-style sample records; the "server" is the
// mock endpoint FakeSyncApi; the log is saved in a real Hive box in a temp folder.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/data/fake_sync_api.dart';
import 'package:supervisor_dashboard/models/conflict_record.dart';
import 'package:supervisor_dashboard/models/household.dart';
import 'package:supervisor_dashboard/models/sync_queue_item.dart';
import 'package:supervisor_dashboard/providers/case_list_provider.dart'
    show clockProvider;
import 'package:supervisor_dashboard/providers/conflict_log_provider.dart';
import 'package:supervisor_dashboard/providers/household_editor_provider.dart';
import 'package:supervisor_dashboard/providers/household_provider.dart';
import 'package:supervisor_dashboard/providers/sync_queue_provider.dart';
import 'package:supervisor_dashboard/providers/visit_provider.dart';
import 'package:supervisor_dashboard/services/conflict_rule.dart';

final nine = DateTime(2026, 12, 24, 9);
final ten = DateTime(2026, 12, 24, 10);
final eleven = DateTime(2026, 12, 24, 11);
final noon = DateTime(2026, 12, 24, 12);

Household household(
  String name, {
  DateTime? at,
  String address = '12 Garden Road',
  String id = 'h1',
}) =>
    Household(id: id, name: name, address: address, updatedAt: at);

void main() {
  late Directory tempDir;
  late Box<String> householdBox;
  late Box<String> visitBox;
  late Box<String> queueBox;
  late Box<String> conflictBox;
  late FakeSyncApi api;
  late DateTime now;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_conflict_test');
    Hive.init(tempDir.path);
    householdBox = await Hive.openBox<String>('households');
    visitBox = await Hive.openBox<String>('visits');
    queueBox = await Hive.openBox<String>('sync_queue');
    conflictBox = await Hive.openBox<String>('conflict_log');
    api = FakeSyncApi();
    now = noon;
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(overrides: [
      householdBoxProvider.overrideWithValue(householdBox),
      visitBoxProvider.overrideWithValue(visitBox),
      syncQueueBoxProvider.overrideWithValue(queueBox),
      conflictLogBoxProvider.overrideWithValue(conflictBox),
      syncApiProvider.overrideWithValue(api),
      syncAutoRetryProvider.overrideWithValue(false),
      clockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  group('the conflict rule: the newer edit wins', () {
    test('a newer local edit is kept and the older server version is discarded', () {
      final r = ConflictRule.resolve(
        local: household('Local', at: ten),
        server: household('Server', at: nine),
      );
      expect(r.winner, ConflictWinner.local);
      expect(r.keepsLocal, isTrue);
      expect(r.kept.name, 'Local');
      expect(r.discarded.name, 'Server');
    });

    test('a newer server version is kept and the older local edit is discarded', () {
      final r = ConflictRule.resolve(
        local: household('Local', at: nine),
        server: household('Server', at: ten),
      );
      expect(r.winner, ConflictWinner.server);
      expect(r.kept.name, 'Server');
      expect(r.discarded.name, 'Local');
    });

    test('with exactly the same time the server version is kept', () {
      final r = ConflictRule.resolve(
        local: household('Local', at: ten),
        server: household('Server', at: ten),
      );
      expect(r.winner, ConflictWinner.server);
      expect(r.discarded.name, 'Local');
    });

    test('a version without updatedAt counts as the oldest', () {
      final r = ConflictRule.resolve(
        local: household('Local'),
        server: household('Server', at: nine),
      );
      expect(r.winner, ConflictWinner.server);

      final both = ConflictRule.resolve(
        local: household('Local', at: nine),
        server: household('Server'),
      );
      expect(both.winner, ConflictWinner.local);
    });

    test('same name and address is not a conflict, even with different times', () {
      expect(
        ConflictRule.isConflict(household('Khan', at: nine), household('Khan', at: ten)),
        isFalse,
      );
    });

    test('a different name or address is a conflict, a different household is not', () {
      expect(ConflictRule.isConflict(household('A'), household('B')), isTrue);
      expect(
        ConflictRule.isConflict(household('A'), household('A', address: 'Elsewhere')),
        isTrue,
      );
      expect(
        ConflictRule.isConflict(household('A'), household('B', id: 'h2')),
        isFalse,
      );
    });
  });

  group('the conflict log', () {
    test('resolving a conflict logs both versions, the winner and the time', () async {
      final c = makeContainer();
      final local = household('Local edit', at: nine);
      final server = household('Server edit', at: ten);
      await c.read(householdProvider.notifier).add(local);

      final record =
          await c.read(conflictResolverProvider).resolve(local: local, server: server);

      expect(record, isNotNull);
      final log = c.read(conflictLogProvider);
      expect(log.length, 1);
      expect(log.single.householdId, 'h1');
      expect(log.single.winner, ConflictWinner.server);
      expect(log.single.kept.name, 'Server edit');
      expect(log.single.discarded.name, 'Local edit');
      expect(log.single.reason, isNotEmpty);
      expect(log.single.resolvedAt, now);
      expect(log.single.dismissed, isFalse);
      // the newer server version is now the household's value
      expect(c.read(householdProvider).single.name, 'Server edit');
    });

    test('when the local edit is newer, the household stays as it is', () async {
      final c = makeContainer();
      final local = household('Local edit', at: ten);
      await c.read(householdProvider.notifier).add(local);

      await c.read(conflictResolverProvider).resolve(
            local: local,
            server: household('Server edit', at: nine),
          );

      expect(c.read(householdProvider).single.name, 'Local edit');
      final log = c.read(conflictLogProvider).single;
      expect(log.winner, ConflictWinner.local);
      expect(log.discarded.name, 'Server edit'); // the older version is logged
    });

    test('identical content is no conflict and nothing is logged', () async {
      final c = makeContainer();
      final record = await c.read(conflictResolverProvider).resolve(
            local: household('Khan', at: nine),
            server: household('Khan', at: ten),
          );

      expect(record, isNull);
      expect(c.read(conflictLogProvider), isEmpty);
    });

    test('the log is saved in Hive and survives a restart', () async {
      final first = makeContainer();
      await first.read(householdProvider.notifier).add(household('Local', at: nine));
      await first.read(conflictResolverProvider).resolve(
            local: household('Local', at: nine),
            server: household('Server', at: ten),
          );

      final restarted = makeContainer();
      final log = restarted.read(conflictLogProvider);
      expect(log.length, 1);
      expect(log.single.kept.name, 'Server');
      expect(log.single.discarded.name, 'Local');
      expect(log.single.kept.updatedAt, ten);
    });

    test('the notice shows the newest open conflict of that household only', () async {
      final c = makeContainer();
      await c.read(householdProvider.notifier).addAll([
        household('One', at: nine),
        household('Two', at: nine, id: 'h2'),
      ]);
      final resolver = c.read(conflictResolverProvider);

      await resolver.resolve(local: household('One', at: nine), server: household('One, server', at: ten));
      await resolver.resolve(
        local: household('Two', at: nine, id: 'h2'),
        server: household('Two, server', at: ten, id: 'h2'),
      );

      expect(c.read(conflictNoticeProvider('h1'))!.kept.name, 'One, server');
      expect(c.read(conflictNoticeProvider('h2'))!.kept.name, 'Two, server');
      expect(c.read(conflictNoticeProvider('h3')), isNull);
    });

    test('dismissing closes the notice but keeps the log entry', () async {
      final c = makeContainer();
      await c.read(householdProvider.notifier).add(household('Local', at: nine));
      final record = await c.read(conflictResolverProvider).resolve(
            local: household('Local', at: nine),
            server: household('Server', at: ten),
          );
      expect(c.read(conflictNoticeProvider('h1')), isNotNull);

      await c.read(conflictLogProvider.notifier).dismiss(record!.id);

      expect(c.read(conflictNoticeProvider('h1')), isNull);
      expect(c.read(conflictLogProvider).length, 1);
      expect(c.read(conflictLogProvider).single.dismissed, isTrue);
    });
  });

  group('syncing a household edited on two devices', () {
    test('the newer edit from the other device wins and the local edit is logged',
        () async {
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('Khan', at: nine));
      await queue.syncNow(manual: true); // the server now holds the 09:00 version

      // Device A (this phone) edits at 12:00 ...
      await c.read(householdEditorProvider).edit(
            c.read(householdProvider).single,
            name: 'Khan (edited here)',
          );
      expect(c.read(syncQueueProvider).unsynced.single.status, SyncStatus.pending);
      // ... device B edited the same household later and already synced.
      api.setServerHousehold(household('Khan (edited elsewhere)', at: DateTime(2026, 12, 24, 12, 30)));

      final summary = await queue.syncNow(manual: true);

      expect(summary.conflicts, 1);
      expect(summary.synced, 1);
      expect(c.read(householdProvider).single.name, 'Khan (edited elsewhere)');
      final log = c.read(conflictLogProvider).single;
      expect(log.winner, ConflictWinner.server);
      expect(log.kept.name, 'Khan (edited elsewhere)');
      expect(log.discarded.name, 'Khan (edited here)'); // nothing was lost
      expect(c.read(syncQueueProvider).unsynced, isEmpty);
      expect(api.serverHouseholds['h1']!['name'], 'Khan (edited elsewhere)');
      expect(c.read(conflictNoticeProvider('h1')), isNotNull);
    });

    test('when the local edit is newer it wins and the older server version is logged',
        () async {
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('Khan', at: nine));
      await queue.syncNow(manual: true);
      await c.read(householdEditorProvider).edit(
            c.read(householdProvider).single,
            name: 'Khan (edited here)',
          ); // 12:00
      api.setServerHousehold(household('Khan (older, elsewhere)', at: eleven));

      final summary = await queue.syncNow(manual: true);

      expect(summary.conflicts, 1);
      expect(c.read(householdProvider).single.name, 'Khan (edited here)');
      final log = c.read(conflictLogProvider).single;
      expect(log.winner, ConflictWinner.local);
      expect(log.discarded.name, 'Khan (older, elsewhere)');
      expect(api.serverHouseholds['h1']!['name'], 'Khan (edited here)');
      expect(c.read(syncQueueProvider).unsynced, isEmpty);
    });

    test('no conflict when the server has no copy of the household', () async {
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('Khan', at: nine));

      final summary = await queue.syncNow(manual: true);

      expect(summary.conflicts, 0);
      expect(c.read(conflictLogProvider), isEmpty);
      expect(c.read(syncQueueProvider).unsynced, isEmpty);
    });

    test('no conflict when the server copy has the same name and address', () async {
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('Khan', at: nine));
      api.setServerHousehold(household('Khan', at: ten));

      final summary = await queue.syncNow(manual: true);

      expect(summary.conflicts, 0);
      expect(c.read(conflictLogProvider), isEmpty);
      expect(c.read(householdProvider).single.name, 'Khan');
    });

    test('a later edit of a version this device already synced is not a conflict',
        () async {
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('Khan', at: nine));
      await queue.syncNow(manual: true);
      now = noon;
      await c.read(householdEditorProvider).edit(
            c.read(householdProvider).single,
            name: 'Khan (second edit)',
          );

      final summary = await queue.syncNow(manual: true);

      expect(summary.conflicts, 0);
      expect(c.read(conflictLogProvider), isEmpty);
      expect(api.serverHouseholds['h1']!['name'], 'Khan (second edit)');
    });

    test('editing a synced household queues it again and sends the new version',
        () async {
      final c = makeContainer();
      final queue = c.read(syncQueueProvider.notifier);
      await c.read(householdProvider.notifier).add(household('Khan', at: nine));
      await queue.syncNow(manual: true);
      expect(c.read(syncQueueProvider).unsynced, isEmpty);

      await c.read(householdEditorProvider).edit(
            c.read(householdProvider).single,
            address: '99 New Road',
          );

      final item = c.read(syncQueueProvider).unsynced.single;
      expect(item.status, SyncStatus.pending);
      expect(item.attempts, 0);
      final summary = await queue.syncNow(manual: true);
      expect(api.serverHouseholds['h1']!['address'], '99 New Road');
      expect(api.uploaded, ['household:h1', 'household:h1']);
      // the server held the version this device had synced itself: no conflict
      expect(summary.conflicts, 0);
      expect(c.read(conflictLogProvider), isEmpty);
    });
  });
}
