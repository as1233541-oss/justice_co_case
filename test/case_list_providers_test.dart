// Unit tests for the case list providers. All data is generated sample data
// (lib/data/sample_data.dart); the households and visits are saved in a real
// Hive box in a temporary folder, so "loading" really reads the cache.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/data/sample_data.dart';
import 'package:supervisor_dashboard/models/visit.dart';
import 'package:supervisor_dashboard/providers/case_list_provider.dart';
import 'package:supervisor_dashboard/providers/household_provider.dart';
import 'package:supervisor_dashboard/providers/visit_provider.dart';

final fixedNow = DateTime(2026, 12, 21, 12, 0);
final households = SampleData.households(count: 20);
final visits = SampleData.visits(households, now: fixedNow);

bool isToday(DateTime d) =>
    d.year == fixedNow.year && d.month == fixedNow.month && d.day == fixedNow.day;

// Expected values, worked out straight from the raw sample data (not through
// the providers), so the tests do not just repeat the code under test.
final idsVisitedToday =
    visits.where((v) => isToday(v.visitedAt)).map((v) => v.householdId).toSet();
final idsWithPending =
    visits.where((v) => !v.synced).map((v) => v.householdId).toSet();

void main() {
  late Directory tempDir;
  late Box<String> householdBox;
  late Box<String> visitBox;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_case_list_test');
    Hive.init(tempDir.path);
    householdBox = await Hive.openBox<String>('households');
    visitBox = await Hive.openBox<String>('visits');
  });

  tearDown(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(overrides: [
      householdBoxProvider.overrideWithValue(householdBox),
      visitBoxProvider.overrideWithValue(visitBox),
      clockProvider.overrideWithValue(() => fixedNow),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  Future<ProviderContainer> seededContainer() async {
    final container = makeContainer();
    await container.read(householdProvider.notifier).addAll(households);
    await container.read(visitProvider.notifier).addAll(visits);
    return container;
  }

  Set<String> idsOf(ProviderContainer c) =>
      c.read(filteredCasesProvider).map((i) => i.household.id).toSet();

  group('sample data', () {
    test('is generated the same way every time', () {
      final a = SampleData.households(count: 5, seed: 1);
      final b = SampleData.households(count: 5, seed: 1);
      expect(a.map((h) => '${h.id}|${h.name}|${h.address}').toList(),
          b.map((h) => '${h.id}|${h.name}|${h.address}').toList());
    });

    test('covers every case the filters need', () {
      expect(households.length, 20);
      expect(idsVisitedToday, isNotEmpty);
      expect(idsVisitedToday.length, lessThan(households.length));
      expect(idsWithPending, isNotEmpty);
    });
  });

  group('loading households and visits', () {
    test('providers start from what is saved in Hive', () async {
      await seededContainer();

      final restarted = makeContainer(); // new container, same Hive boxes
      expect(restarted.read(householdProvider).length, households.length);
      expect(restarted.read(visitProvider).length, visits.length);
    });

    test('every household appears with its visit summary', () async {
      final c = await seededContainer();

      final items = c.read(caseItemsProvider);
      expect(items.length, households.length);
      for (final item in items) {
        final own = visits.where((v) => v.householdId == item.household.id);
        expect(item.visitCount, own.length);
        expect(item.pendingSyncCount, own.where((v) => !v.synced).length);
        expect(item.visitedToday, own.any((v) => isToday(v.visitedAt)));
      }
    });
  });

  group('filtering the list', () {
    test('no filter shows every household, sorted by name', () async {
      final c = await seededContainer();

      final names = c
          .read(filteredCasesProvider)
          .map((i) => i.household.name.toLowerCase())
          .toList();
      expect(names.length, households.length);
      expect(names, [...names]..sort());
    });

    test('"Visited today" shows only households visited today', () async {
      final c = await seededContainer();
      c.read(caseFilterProvider.notifier).setStatus(CaseStatusFilter.visitedToday);

      expect(idsOf(c), idsVisitedToday);
    });

    test('"Not visited today" shows the rest', () async {
      final c = await seededContainer();
      c.read(caseFilterProvider.notifier)
          .setStatus(CaseStatusFilter.notVisitedToday);

      final all = households.map((h) => h.id).toSet();
      expect(idsOf(c), all.difference(idsVisitedToday));
    });

    test('"Pending sync" shows households with an unsynced visit', () async {
      final c = await seededContainer();
      c.read(caseFilterProvider.notifier).setStatus(CaseStatusFilter.pendingSync);

      expect(idsOf(c), idsWithPending);
    });

    test('search matches name or address, ignoring capital letters', () async {
      final c = await seededContainer();
      final word = households.first.name.split(' ').first.toUpperCase();
      c.read(caseFilterProvider.notifier).setQuery(word);

      final expected = households
          .where((h) =>
              h.name.toLowerCase().contains(word.toLowerCase()) ||
              h.address.toLowerCase().contains(word.toLowerCase()))
          .map((h) => h.id)
          .toSet();
      expect(expected, isNotEmpty);
      expect(idsOf(c), expected);
    });

    test('a filter and a search work together', () async {
      final c = await seededContainer();
      final word = households.first.name.split(' ').first;
      c.read(caseFilterProvider.notifier)
        ..setStatus(CaseStatusFilter.pendingSync)
        ..setQuery(word);

      final expected = households
          .where((h) =>
              idsWithPending.contains(h.id) &&
              (h.name.toLowerCase().contains(word.toLowerCase()) ||
                  h.address.toLowerCase().contains(word.toLowerCase())))
          .map((h) => h.id)
          .toSet();
      expect(idsOf(c), expected);
    });

    test('reset brings back the full list', () async {
      final c = await seededContainer();
      final filter = c.read(caseFilterProvider.notifier);
      filter.setStatus(CaseStatusFilter.visitedToday);
      filter.setQuery('zzz-no-match');
      expect(c.read(filteredCasesProvider), isEmpty);

      filter.reset();
      expect(c.read(filteredCasesProvider).length, households.length);
    });
  });

  group('selecting a household', () {
    test('nothing is selected at first', () async {
      final c = await seededContainer();
      expect(c.read(selectedHouseholdProvider), isNull);
      expect(c.read(selectedVisitsProvider), isEmpty);
    });

    test('selecting a household exposes it and its visits, newest first',
        () async {
      final c = await seededContainer();
      final target = households.firstWhere(
          (h) => visits.where((v) => v.householdId == h.id).length >= 2);

      c.read(selectedHouseholdIdProvider.notifier).select(target.id);

      expect(c.read(selectedHouseholdProvider)!.id, target.id);
      final shown = c.read(selectedVisitsProvider);
      final expected = visits.where((v) => v.householdId == target.id).toList()
        ..sort((a, b) => b.visitedAt.compareTo(a.visitedAt));
      expect(shown.map((v) => v.id).toList(), expected.map((v) => v.id).toList());
    });

    test('selecting another household replaces the selection', () async {
      final c = await seededContainer();
      final selection = c.read(selectedHouseholdIdProvider.notifier);

      selection.select(households[0].id);
      selection.select(households[1].id);

      expect(c.read(selectedHouseholdProvider)!.id, households[1].id);
    });

    test('clear removes the selection', () async {
      final c = await seededContainer();
      final selection = c.read(selectedHouseholdIdProvider.notifier);
      selection.select(households.first.id);

      selection.clear();

      expect(c.read(selectedHouseholdProvider), isNull);
    });

    test('deleting the selected household clears the selection', () async {
      final c = await seededContainer();
      final id = households.first.id;
      c.read(selectedHouseholdIdProvider.notifier).select(id);

      await c.read(householdProvider.notifier).remove(id);

      expect(c.read(selectedHouseholdProvider), isNull);
      expect(c.read(selectedVisitsProvider), isEmpty);
    });
  });

  group('changes show up in the list', () {
    test('adding a visit updates the household summary', () async {
      final c = await seededContainer();
      final id = households.first.id;
      final before = c.read(caseItemsProvider).firstWhere((i) => i.household.id == id);

      await c.read(visitProvider.notifier).add(Visit(
            id: 'v-new',
            householdId: id,
            visitedAt: fixedNow,
            synced: false,
          ));

      final after = c.read(caseItemsProvider).firstWhere((i) => i.household.id == id);
      expect(after.visitCount, before.visitCount + 1);
      expect(after.visitedToday, isTrue);
      expect(after.pendingSyncCount, before.pendingSyncCount + 1);
      expect(after.lastVisit, fixedNow);
    });
  });
}
