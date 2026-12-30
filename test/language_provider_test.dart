// The language choice is saved in a real Hive box, so it is remembered after a restart.
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/providers/language_provider.dart';

void main() {
  late Directory tempDir;
  late Box<String> box;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_language_test');
    Hive.init(tempDir.path);
    box = await Hive.openBox<String>('settings');
  });

  tearDown(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [settingsBoxProvider.overrideWithValue(box)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('the app starts in English when nothing is saved', () {
    expect(makeContainer().read(languageProvider), const Locale('en'));
  });

  test('switching to Urdu changes the locale and saves the choice in Hive', () async {
    final c = makeContainer();

    await c.read(languageProvider.notifier).setLanguage('ur');

    expect(c.read(languageProvider), const Locale('ur'));
    expect(box.get('language'), 'ur');
  });

  test('the choice is remembered after a restart', () async {
    await makeContainer().read(languageProvider.notifier).setLanguage('ur');

    final restarted = makeContainer(); // new container, same Hive box
    expect(restarted.read(languageProvider), const Locale('ur'));

    await restarted.read(languageProvider.notifier).setLanguage('en');
    expect(makeContainer().read(languageProvider), const Locale('en'));
  });

  test('an unknown saved value falls back to English', () async {
    await box.put('language', 'fr');
    expect(makeContainer().read(languageProvider), const Locale('en'));
  });
}
