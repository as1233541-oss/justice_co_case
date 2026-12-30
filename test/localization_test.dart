// Widget tests for the language switch: they open the real app, switch the
// language in Settings, and check key labels in English and Urdu, the
// right-to-left direction, and that the case list and unsynced screens do not
// overflow on a small phone. All data is generated sample data.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supervisor_dashboard/data/fake_sync_api.dart';
import 'package:supervisor_dashboard/data/sample_data.dart';
import 'package:supervisor_dashboard/main.dart' show SupervisorApp;
import 'package:supervisor_dashboard/providers/conflict_log_provider.dart';
import 'package:supervisor_dashboard/providers/household_provider.dart';
import 'package:supervisor_dashboard/providers/language_provider.dart';
import 'package:supervisor_dashboard/providers/sync_queue_provider.dart';
import 'package:supervisor_dashboard/providers/visit_provider.dart';
import 'package:supervisor_dashboard/widgets/case_tile.dart';

import 'support/memory_repositories.dart';

/// Opens the app with 6 sample households and their visits.
/// [savedLanguage] is what the settings box held at start-up (null = nothing saved).
Future<void> pumpApp(
  WidgetTester tester, {
  String? savedLanguage,
  Size size = const Size(400, 900),
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final households = SampleData.households(count: 6);
  final visits = SampleData.visits(households, now: DateTime.now());

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        householdRepositoryProvider.overrideWithValue(MemoryHouseholdRepository(households)),
        visitRepositoryProvider.overrideWithValue(MemoryVisitRepository(visits)),
        syncQueueRepositoryProvider.overrideWithValue(MemorySyncQueueRepository()),
        conflictLogRepositoryProvider.overrideWithValue(MemoryConflictLogRepository()),
        settingsRepositoryProvider.overrideWithValue(MemorySettingsRepository(savedLanguage)),
        syncApiProvider.overrideWithValue(FakeSyncApi()),
        syncAutoRetryProvider.overrideWithValue(false),
      ],
      child: const SupervisorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

TextDirection directionOf(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(Scaffold).last));

Future<void> openSettingsAndChoose(WidgetTester tester, String settingsTooltip, String language) async {
  await tester.tap(find.byTooltip(settingsTooltip));
  await tester.pumpAndSettle();
  await tester.tap(find.text(language));
  await tester.pumpAndSettle();
}

void main() {
  group('language switch', () {
    testWidgets('the app opens in English, left to right', (tester) async {
      await pumpApp(tester);

      expect(find.text('Supervisor Dashboard'), findsOneWidget);
      expect(find.text('Total Households'), findsOneWidget);
      expect(find.text('Visits Today'), findsOneWidget);
      expect(find.text('Pending Sync'), findsOneWidget);
      expect(directionOf(tester), TextDirection.ltr);
    });

    testWidgets('switching to Urdu in Settings changes the labels and flips to right to left',
        (tester) async {
      await pumpApp(tester);

      await openSettingsAndChoose(tester, 'Settings', 'اردو');
      expect(find.text('زبان'), findsOneWidget); // the settings page itself is Urdu now
      expect(directionOf(tester), TextDirection.rtl);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('سپروائزر ڈیش بورڈ'), findsOneWidget);
      expect(find.text('کل گھرانے'), findsOneWidget);
      expect(find.text('آج کے دورے'), findsOneWidget);
      expect(find.text('سنک باقی ہے'), findsOneWidget);
      expect(find.text('Total Households'), findsNothing);
      expect(directionOf(tester), TextDirection.rtl);
    });

    testWidgets('switching back to English restores the labels and left to right',
        (tester) async {
      await pumpApp(tester, savedLanguage: 'ur');
      expect(find.text('کل گھرانے'), findsOneWidget);

      await openSettingsAndChoose(tester, 'ترتیبات', 'English');
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Total Households'), findsOneWidget);
      expect(find.text('Visits Today'), findsOneWidget);
      expect(find.text('Pending Sync'), findsOneWidget);
      expect(directionOf(tester), TextDirection.ltr);
    });

    testWidgets('a saved Urdu choice is used when the app starts', (tester) async {
      await pumpApp(tester, savedLanguage: 'ur');

      expect(find.text('سپروائزر ڈیش بورڈ'), findsOneWidget);
      expect(directionOf(tester), TextDirection.rtl);
    });
  });

  group('case list', () {
    testWidgets('English labels', (tester) async {
      await pumpApp(tester, size: const Size(320, 640));

      await tester.tap(find.byTooltip('Case list'));
      await tester.pumpAndSettle();

      expect(find.text('Case list'), findsOneWidget);
      expect(find.text('Search name or address'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'All'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Pending sync'), findsOneWidget);
      expect(find.text('6 of 6 households'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Urdu labels, right to left, no overflow on a 320 dp phone',
        (tester) async {
      await pumpApp(tester, savedLanguage: 'ur', size: const Size(320, 640));

      await tester.tap(find.byTooltip('کیسز کی فہرست'));
      await tester.pumpAndSettle();

      expect(find.text('کیسز کی فہرست'), findsOneWidget);
      expect(find.text('نام یا پتہ تلاش کریں'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'تمام'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'آج دورہ ہوا'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'سنک باقی'), findsOneWidget);
      expect(find.text('6 میں سے 6 گھرانے'), findsOneWidget);
      expect(directionOf(tester), TextDirection.rtl);
      expect(tester.takeException(), isNull);

      // selecting a household opens the details panel, also in Urdu
      await tester.tap(find.byType(CaseTile).first);
      await tester.pumpAndSettle();
      expect(find.text('دورہ شامل کریں'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('filter chips and the empty message work in Urdu', (tester) async {
      await pumpApp(tester, savedLanguage: 'ur', size: const Size(320, 640));
      await tester.tap(find.byTooltip('کیسز کی فہرست'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'zzz-no-match');
      await tester.pumpAndSettle();

      expect(find.text('تلاش یا فلٹر سے کوئی گھرانہ نہیں ملا۔'), findsOneWidget);
      expect(find.text('6 میں سے 0 گھرانے'), findsOneWidget);
    });
  });

  group('unsynced records screen', () {
    testWidgets('English labels, no overflow on a 320 dp phone', (tester) async {
      await pumpApp(tester, size: const Size(320, 640));

      await tester.tap(find.text('Tap to see the list'));
      await tester.pumpAndSettle();

      expect(find.text('Unsynced records'), findsOneWidget);
      expect(find.text('Retry now'), findsOneWidget);
      expect(find.text('Mock server online'), findsOneWidget);
      expect(find.textContaining('Waiting to sync'), findsOneWidget);
      expect(directionOf(tester), TextDirection.ltr);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Urdu labels, right to left, no overflow on a 320 dp phone',
        (tester) async {
      await pumpApp(tester, savedLanguage: 'ur', size: const Size(320, 640));

      await tester.tap(find.text('فہرست دیکھنے کے لیے ٹیپ کریں'));
      await tester.pumpAndSettle();

      expect(find.text('غیر سنک شدہ ریکارڈ'), findsOneWidget);
      expect(find.text('ابھی دوبارہ کوشش کریں'), findsOneWidget);
      expect(find.text('ماک سرور آن لائن'), findsOneWidget);
      expect(find.textContaining('سنک کے منتظر'), findsOneWidget);
      expect(directionOf(tester), TextDirection.rtl);
      expect(tester.takeException(), isNull);
    });
  });
}
