// Localisation: every visible string of the app is a member of this class.
// app_strings_en.dart and app_strings_ur.dart each implement all of them, so a
// string missing in one language is a compile error. Screens read them with
// AppStrings.of(context).
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/household.dart';
import 'app_strings_en.dart';
import 'app_strings_ur.dart';

abstract class AppStrings {
  const AppStrings();

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;

  static const LocalizationsDelegate<AppStrings> delegate = _AppStringsDelegate();
  static const List<Locale> supportedLocales = [Locale('en'), Locale('ur')];

  // ---- dates (shared code, language-specific words) ----
  List<String> get months;
  String get am;
  String get pm;
  String get dateSeparator;

  String formatDateTime(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final suffix = d.hour >= 12 ? pm : am;
    return '${d.day} ${months[d.month - 1]}$dateSeparator$hour:$minute $suffix';
  }

  /// Known error messages from the sync service are translated; others are shown as they are.
  String errorText(String raw) {
    switch (raw) {
      case 'No internet connection':
        return errorNoInternet;
      case 'Rejected by server':
        return errorRejected;
      case 'The server took too long to answer':
        return errorTimeout;
      default:
        return raw;
    }
  }

  String describeVersion(Household h) =>
      '"${h.name}, ${h.address}" (${editedOn(h.updatedAt)})';

  // ---- dashboard and settings ----
  String get appTitle;
  String get overview;
  String get sampleDataNote;
  String get totalHouseholds;
  String get visitsToday;
  String get pendingSyncCard;
  String get caseListTooltip;
  String get settingsTitle;
  String get languageTitle;
  String get languageHelp;

  // ---- sample data buttons ----
  String get generateSampleData;
  String get addSampleHousehold;
  String get addSampleVisit;
  String get markAllSynced;
  String get addHouseholdFirst;

  // ---- dashboard sync banner ----
  String pendingUploads(int count);
  String get tapToSeeList;
  String get retrySync;

  // ---- case list ----
  String get caseListTitle;
  String get searchHint;
  String get filterAll;
  String get filterVisitedToday;
  String get filterNotVisitedToday;
  String get filterPendingSync;
  String householdsShown(int shown, int total);
  String get noHouseholdsYet;
  String get noMatches;
  String visitsCount(int count);
  String lastVisit(String time);
  String pendingSyncCount(int count);

  // ---- household panel ----
  String get selectHousehold;
  String get editHousehold;
  String get clearSelection;
  String lastEdited(String time);
  String get addVisit;
  String visitsHeading(int count);
  String get noVisitsYet;
  String get syncedLabel;
  String get mockServerSection;
  String get otherDeviceNewer;
  String get otherDeviceOlder;
  String get mockServerOnly;
  String serverHoldsVersion(bool newer);
  String get nameLabel;
  String get addressLabel;
  String get cancel;
  String get save;

  // ---- conflicts ----
  String get conflictResolved;
  String conflictKeptLocal(String description);
  String conflictKeptServer(String description);
  String conflictOlderSaved(String description);
  String editedOn(DateTime? time);
  String get dismiss;
  String get viewLog;
  String get conflictLogTitle;
  String get noConflicts;
  String resolvedAt(String time);
  String get reasonLocalNewer;
  String get reasonServerNewer;
  String get reasonTie;
  String get keptThisDevice;
  String get keptServer;
  String get olderSavedServer;
  String get olderSavedThisDevice;

  // ---- unsynced records screen ----
  String get unsyncedTitle;
  String get noSyncYet;
  String get syncHint;
  String lastSync(String time);
  String syncFailedSummary(int synced, int failed, String error);
  String syncOkSummary(int synced, int conflicts);
  String get retryNow;
  String get mockServerOnline;
  String get mockServerHint;
  String waitingToSync(int count);
  String get everythingSynced;
  String recentlySynced(int count);
  String get nothingSyncedYet;
  String syncedOn(String time);
  String queuedAttempts(String time, int attempts);
  String lastErrorLabel(String error);
  String nextRetry(String time);
  String get retriesUsedUp;
  String get statusFailed;
  String get statusPending;
  String visitOnDate(String date);
  String get errorNoInternet;
  String get errorRejected;
  String get errorTimeout;

  // ---- messages after a sync ----
  String get nothingToSync;
  String syncFailedSnack(int synced, int failed, String error);
  String recordsSynced(int count);
  String conflictsResolvedNote(int count);
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ur';

  @override
  Future<AppStrings> load(Locale locale) => SynchronousFuture<AppStrings>(
        locale.languageCode == 'ur' ? const AppStringsUr() : const AppStringsEn(),
      );

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
