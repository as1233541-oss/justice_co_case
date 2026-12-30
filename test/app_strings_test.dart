// Unit tests for the localisation classes: dates, translated error messages and
// that both languages give different words for the key labels.
import 'package:flutter_test/flutter_test.dart';
import 'package:supervisor_dashboard/l10n/app_strings_en.dart';
import 'package:supervisor_dashboard/l10n/app_strings_ur.dart';
import 'package:supervisor_dashboard/models/household.dart';

void main() {
  const en = AppStringsEn();
  const ur = AppStringsUr();

  test('dates are written in the chosen language', () {
    final afternoon = DateTime(2026, 12, 24, 15, 5);
    expect(en.formatDateTime(afternoon), '24 Dec, 3:05 PM');
    expect(ur.formatDateTime(afternoon), '24 دسمبر، 3:05 شام');

    expect(en.formatDateTime(DateTime(2026, 1, 2, 0, 30)), '2 Jan, 12:30 AM');
    expect(ur.formatDateTime(DateTime(2026, 1, 2, 9, 0)), '2 جنوری، 9:00 صبح');
  });

  test('both languages have twelve month names', () {
    expect(en.months.length, 12);
    expect(ur.months.length, 12);
  });

  test('known sync errors are translated, unknown ones are kept as they are', () {
    expect(en.errorText('No internet connection'), 'No internet connection');
    expect(ur.errorText('No internet connection'), 'انٹرنیٹ کنکشن نہیں ہے');
    expect(ur.errorText('Rejected by server'), 'سرور نے مسترد کر دیا');
    expect(ur.errorText('Something else'), 'Something else');
  });

  test('counts use the right word forms', () {
    expect(en.visitsCount(1), '1 visit');
    expect(en.visitsCount(3), '3 visits');
    expect(ur.visitsCount(1), '1 دورہ');
    expect(ur.visitsCount(3), '3 دورے');
    expect(en.householdsShown(2, 6), '2 of 6 households');
    expect(ur.householdsShown(2, 6), '6 میں سے 2 گھرانے');
  });

  test('a household version is described in both languages', () {
    final household = Household(
      id: 'h1',
      name: 'Khan family',
      address: '12 Garden Road',
      updatedAt: DateTime(2026, 12, 24, 9, 0),
    );
    expect(en.describeVersion(household),
        '"Khan family, 12 Garden Road" (edited 24 Dec, 9:00 AM)');
    expect(ur.describeVersion(household),
        '"Khan family, 12 Garden Road" (ترمیم: 24 دسمبر، 9:00 صبح)');
  });

  test('the key labels differ between the languages', () {
    for (final pair in [
      (en.totalHouseholds, ur.totalHouseholds),
      (en.visitsToday, ur.visitsToday),
      (en.pendingSyncCard, ur.pendingSyncCard),
      (en.caseListTitle, ur.caseListTitle),
      (en.unsyncedTitle, ur.unsyncedTitle),
      (en.retryNow, ur.retryNow),
      (en.addVisit, ur.addVisit),
    ]) {
      expect(pair.$1, isNot(pair.$2));
    }
  });
}
