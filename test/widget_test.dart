// Unit tests: adding, persisting and removing a household updates the
// Riverpod provider state (and the Hive box behind it).
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/models/household.dart';
import 'package:supervisor_dashboard/providers/household_provider.dart';

void main() {
  late Directory tempDir;
  late Box<String> box;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_household_test');
    Hive.init(tempDir.path);
    box = await Hive.openBox<String>('households');
  });

  tearDown(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [householdBoxProvider.overrideWithValue(box)],
    );
    addTearDown(container.dispose);
    return container;
  }

  const household = Household(id: '1', name: 'Khan family', address: 'Street 5');

  test('adding a household updates the provider state', () async {
    final container = makeContainer();
    expect(container.read(householdProvider), isEmpty);

    await container.read(householdProvider.notifier).add(household);

    final state = container.read(householdProvider);
    expect(state.length, 1);
    expect(state.first.name, 'Khan family');
  });

  test('an added household is saved in Hive and reloaded later', () async {
    await makeContainer().read(householdProvider.notifier).add(household);
    expect(box.length, 1);

    final reopened = makeContainer(); // simulates restarting the app
    expect(reopened.read(householdProvider).single.id, '1');
  });

  test('removing a household updates the state and Hive', () async {
    final container = makeContainer();
    final notifier = container.read(householdProvider.notifier);
    await notifier.add(household);

    await notifier.remove('1');

    expect(container.read(householdProvider), isEmpty);
    expect(box.isEmpty, isTrue);
  });
}
