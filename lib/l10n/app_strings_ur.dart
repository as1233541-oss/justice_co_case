// Urdu strings (اردو). Every member of AppStrings must be here (and in app_strings_en.dart).
import 'app_strings.dart';

class AppStringsUr extends AppStrings {
  const AppStringsUr();

  List<String> get months => const ['جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'];
  String get am => 'صبح';
  String get pm => 'شام';
  String get dateSeparator => '، ';

  String get appTitle => 'سپروائزر ڈیش بورڈ';
  String get overview => 'جائزہ';
  String get sampleDataNote => 'نمونہ ڈیٹا دکھایا جا رہا ہے';
  String get totalHouseholds => 'کل گھرانے';
  String get visitsToday => 'آج کے دورے';
  String get pendingSyncCard => 'سنک باقی ہے';
  String get caseListTooltip => 'کیسز کی فہرست';
  String get settingsTitle => 'ترتیبات';
  String get languageTitle => 'زبان';
  String get languageHelp => 'یہ انتخاب ایپ بند کرنے کے بعد بھی یاد رہتا ہے۔';

  String get generateSampleData => 'نمونہ ڈیٹا بنائیں';
  String get addSampleHousehold => 'نمونہ گھرانہ شامل کریں';
  String get addSampleVisit => 'نمونہ دورہ شامل کریں';
  String get markAllSynced => 'سب کو سنک شدہ کریں';
  String get addHouseholdFirst => 'پہلے کوئی گھرانہ شامل کریں۔';

  String pendingUploads(int count) => 'زیرِ التوا اپ لوڈ: $count';
  String get tapToSeeList => 'فہرست دیکھنے کے لیے ٹیپ کریں';
  String get retrySync => 'سنک دوبارہ کریں';

  String get caseListTitle => 'کیسز کی فہرست';
  String get searchHint => 'نام یا پتہ تلاش کریں';
  String get filterAll => 'تمام';
  String get filterVisitedToday => 'آج دورہ ہوا';
  String get filterNotVisitedToday => 'آج دورہ نہیں ہوا';
  String get filterPendingSync => 'سنک باقی';
  String householdsShown(int shown, int total) => '$total میں سے $shown گھرانے';
  String get noHouseholdsYet => 'ابھی کوئی گھرانہ نہیں۔ ڈیش بورڈ پر "نمونہ ڈیٹا بنائیں" استعمال کریں۔';
  String get noMatches => 'تلاش یا فلٹر سے کوئی گھرانہ نہیں ملا۔';
  String visitsCount(int count) => count == 1 ? '1 دورہ' : '$count دورے';
  String lastVisit(String time) => 'آخری: $time';
  String pendingSyncCount(int count) => '$count سنک باقی';

  String get selectHousehold => 'دورے دیکھنے کے لیے کوئی گھرانہ منتخب کریں۔';
  String get editHousehold => 'گھرانے میں ترمیم کریں';
  String get clearSelection => 'انتخاب ختم کریں';
  String lastEdited(String time) => 'آخری ترمیم: $time';
  String get addVisit => 'دورہ شامل کریں';
  String visitsHeading(int count) => 'دورے ($count)';
  String get noVisitsYet => 'ابھی کوئی دورہ نہیں۔';
  String get syncedLabel => 'سنک ہو گیا';
  String get mockServerSection => 'ماک سرور (تنازعہ کا اصول آزمانے کے لیے)';
  String get otherDeviceNewer => 'دوسرے ڈیوائس پر ترمیم (نئی)';
  String get otherDeviceOlder => 'دوسرے ڈیوائس پر ترمیم (پرانی)';
  String get mockServerOnly => 'یہ صرف ماک سرور کے ساتھ دستیاب ہے۔';
  String serverHoldsVersion(bool newer) => 'ماک سرور پر اب ${newer ? 'نیا' : 'پرانا'} ورژن موجود ہے جو دوسرے ڈیوائس پر ایڈٹ ہوا۔ یہاں اس گھرانے میں ترمیم کریں، پھر سنک کریں۔';
  String get nameLabel => 'نام';
  String get addressLabel => 'پتہ';
  String get cancel => 'منسوخ کریں';
  String get save => 'محفوظ کریں';

  String get conflictResolved => 'تنازعہ حل ہو گیا';
  String conflictKeptLocal(String description) => 'اس ڈیوائس پر کی گئی ترمیم نئی تھی اور محفوظ رکھی گئی: $description۔';
  String conflictKeptServer(String description) => 'دوسرے ڈیوائس کی ترمیم نئی تھی اور محفوظ رکھی گئی: $description۔';
  String conflictOlderSaved(String description) => 'پرانا ورژن $description تنازعات کے لاگ میں محفوظ ہے۔';
  String editedOn(DateTime? time) => time == null ? 'نامعلوم وقت پر ترمیم ہوئی' : 'ترمیم: ${formatDateTime(time)}';
  String get dismiss => 'بند کریں';
  String get viewLog => 'لاگ دیکھیں';
  String get conflictLogTitle => 'تنازعات کا لاگ';
  String get noConflicts => 'ابھی تک کوئی تنازعہ نہیں۔';
  String resolvedAt(String time) => 'حل ہوا: $time';
  String get reasonLocalNewer => 'مقامی ترمیم سرور کے ورژن سے نئی ہے';
  String get reasonServerNewer => 'سرور کا ورژن مقامی ترمیم سے نیا ہے';
  String get reasonTie => 'دونوں ترمیموں کا وقت ایک ہی ہے؛ سرور کا ورژن رکھا گیا';
  String get keptThisDevice => 'محفوظ رکھا (اس ڈیوائس کا)';
  String get keptServer => 'محفوظ رکھا (سرور / دوسرا ڈیوائس)';
  String get olderSavedServer => 'پرانا، یہاں محفوظ (سرور)';
  String get olderSavedThisDevice => 'پرانا، یہاں محفوظ (اس ڈیوائس کا)';

  String get unsyncedTitle => 'غیر سنک شدہ ریکارڈ';
  String get noSyncYet => 'ابھی تک سنک کی کوشش نہیں ہوئی';
  String get syncHint => 'ریکارڈ خود بخود بھیجے جاتے ہیں؛ آپ "ابھی دوبارہ کوشش کریں" بھی دبا سکتے ہیں۔';
  String lastSync(String time) => 'آخری سنک: $time';
  String syncFailedSummary(int synced, int failed, String error) => '$synced سنک ہوئے، $failed ناکام ($error)';
  String syncOkSummary(int synced, int conflicts) => '$synced سنک ہوئے، کوئی خرابی نہیں${conflicts > 0 ? '، $conflicts تنازعہ حل ہوئے' : ''}';
  String get retryNow => 'ابھی دوبارہ کوشش کریں';
  String get mockServerOnline => 'ماک سرور آن لائن';
  String get mockServerHint => 'ناکام سنک اور دوبارہ کوشش آزمانے کے لیے بند کریں';
  String waitingToSync(int count) => 'سنک کے منتظر ($count)';
  String get everythingSynced => 'سب کچھ سنک ہو چکا ہے۔';
  String recentlySynced(int count) => 'حال ہی میں سنک ہوئے ($count)';
  String get nothingSyncedYet => 'ابھی کچھ بھی سنک نہیں ہوا۔';
  String syncedOn(String time) => 'سنک ہوا: $time';
  String queuedAttempts(String time, int attempts) => 'قطار میں: $time  |  کوششیں: $attempts';
  String lastErrorLabel(String error) => 'آخری خرابی: $error';
  String nextRetry(String time) => 'اگلی خودکار کوشش: $time';
  String get retriesUsedUp => 'خودکار کوششیں ختم ہو گئیں۔ "ابھی دوبارہ کوشش کریں" دبائیں۔';
  String get statusFailed => 'ناکام';
  String get statusPending => 'زیرِ التوا';
  String visitOnDate(String date) => 'دورہ: $date';
  String get errorNoInternet => 'انٹرنیٹ کنکشن نہیں ہے';
  String get errorRejected => 'سرور نے مسترد کر دیا';
  String get errorTimeout => 'سرور نے جواب دینے میں بہت دیر کی';

  String get nothingToSync => 'سنک کرنے کے لیے کچھ نہیں۔';
  String syncFailedSnack(int synced, int failed, String error) => '$synced سنک ہوئے، $failed ناکام: $error۔ ناکام ریکارڈ قطار میں رہتے ہیں۔';
  String recordsSynced(int count) => count == 1 ? '1 ریکارڈ سنک ہو گیا۔' : '$count ریکارڈ سنک ہو گئے۔';
  String conflictsResolvedNote(int count) => ' $count تنازعہ حل ہوئے: نئی ترمیم رکھی گئی اور پرانا ورژن تنازعات کے لاگ میں محفوظ ہوا۔';
}
