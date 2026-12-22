import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/models/household.dart';
import 'package:supervisor_dashboard/models/visit.dart';
import 'package:supervisor_dashboard/providers/dashboard_stats_provider.dart';
import 'package:supervisor_dashboard/providers/household_provider.dart';
import 'package:supervisor_dashboard/providers/visit_provider.dart';

void main() {
  late Directory tempDir;
  late Box<String> householdBox;
  late Box<String> visitBox;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_stats_test');
    Hive.init(tempDir.path);
    householdBox = await Hive.openBox<String>('households');
    visitBox = await Hive.openBox<String>('visits');
  });

  tearDown(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  test('dashboard counts come from the household and visit lists', () async {
    final container = ProviderContainer(overrides: [
      householdBoxProvider.overrideWithValue(householdBox),
      visitBoxProvider.overrideWithValue(visitBox),
    ]);
    addTearDown(container.dispose);

    final households = container.read(householdProvider.notifier);
    final visits = container.read(visitProvider.notifier);
    final now = DateTime.now();

    await households.add(const Household(id: 'h1', name: 'A', address: 'x'));
    await households.add(const Household(id: 'h2', name: 'B', address: 'y'));
    await visits.add(Visit(id: 'v1', householdId: 'h1', visitedAt: now, synced: false));
    await visits.add(Visit(id: 'v2', householdId: 'h2', visitedAt: now, synced: true));
    await visits.add(Visit(
      id: 'v3',
      householdId: 'h1',
      visitedAt: now.subtract(const Duration(days: 2)),
      synced: false,
    ));

    final stats = container.read(dashboardStatsProvider);
    expect(stats.totalHouseholds, 2);
    expect(stats.visitsToday, 2);
    expect(stats.pendingSync, 2);

    await visits.markAllSynced();
    expect(container.read(dashboardStatsProvider).pendingSync, 0);
  });
}
