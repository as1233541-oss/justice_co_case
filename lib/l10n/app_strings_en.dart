// English strings. Every member of AppStrings must be here (and in app_strings_ur.dart).
import 'app_strings.dart';

class AppStringsEn extends AppStrings {
  const AppStringsEn();

  List<String> get months => const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String get am => 'AM';
  String get pm => 'PM';
  String get dateSeparator => ', ';

  String get appTitle => 'Supervisor Dashboard';
  String get overview => 'Overview';
  String get sampleDataNote => 'Showing sample data';
  String get totalHouseholds => 'Total Households';
  String get visitsToday => 'Visits Today';
  String get pendingSyncCard => 'Pending Sync';
  String get caseListTooltip => 'Case list';
  String get settingsTitle => 'Settings';
  String get languageTitle => 'Language';
  String get languageHelp => 'The choice is remembered after you close the app.';

  String get generateSampleData => 'Generate sample data';
  String get addSampleHousehold => 'Add sample household';
  String get addSampleVisit => 'Add sample visit';
  String get markAllSynced => 'Mark all synced';
  String get addHouseholdFirst => 'Add a household first.';

  String pendingUploads(int count) => 'Pending uploads: $count';
  String get tapToSeeList => 'Tap to see the list';
  String get retrySync => 'Retry Sync';

  String get caseListTitle => 'Case list';
  String get searchHint => 'Search name or address';
  String get filterAll => 'All';
  String get filterVisitedToday => 'Visited today';
  String get filterNotVisitedToday => 'Not visited today';
  String get filterPendingSync => 'Pending sync';
  String householdsShown(int shown, int total) => '$shown of $total households';
  String get noHouseholdsYet => 'No households yet. Use "Generate sample data" on the dashboard.';
  String get noMatches => 'No households match the search or filter.';
  String visitsCount(int count) => count == 1 ? '1 visit' : '$count visits';
  String lastVisit(String time) => 'Last: $time';
  String pendingSyncCount(int count) => '$count pending sync';

  String get selectHousehold => 'Select a household to see its visits.';
  String get editHousehold => 'Edit household';
  String get clearSelection => 'Clear selection';
  String lastEdited(String time) => 'Last edited $time';
  String get addVisit => 'Add visit';
  String visitsHeading(int count) => 'Visits ($count)';
  String get noVisitsYet => 'No visits yet.';
  String get syncedLabel => 'Synced';
  String get mockServerSection => 'Mock server (for trying the conflict rule)';
  String get otherDeviceNewer => 'Other device edited it (newer)';
  String get otherDeviceOlder => 'Other device edited it (older)';
  String get mockServerOnly => 'Only available with the mock server.';
  String serverHoldsVersion(bool newer) => 'The mock server now holds ${newer ? 'a newer' : 'an older'} version edited on another device. Edit this household here, then sync.';
  String get nameLabel => 'Name';
  String get addressLabel => 'Address';
  String get cancel => 'Cancel';
  String get save => 'Save';

  String get conflictResolved => 'Conflict resolved';
  String conflictKeptLocal(String description) => 'The edit made on this device was newer and was kept: $description.';
  String conflictKeptServer(String description) => 'The edit from the other device was newer and was kept: $description.';
  String conflictOlderSaved(String description) => 'The older version $description is saved in the conflict log.';
  String editedOn(DateTime? time) => time == null ? 'edited at an unknown time' : 'edited ${formatDateTime(time)}';
  String get dismiss => 'Dismiss';
  String get viewLog => 'View log';
  String get conflictLogTitle => 'Conflict log';
  String get noConflicts => 'No conflicts so far.';
  String resolvedAt(String time) => 'Resolved $time';
  String get reasonLocalNewer => 'The local edit is newer than the server version';
  String get reasonServerNewer => 'The server version is newer than the local edit';
  String get reasonTie => 'Both edits have the same time; the server version is kept';
  String get keptThisDevice => 'KEPT (this device)';
  String get keptServer => 'KEPT (server / other device)';
  String get olderSavedServer => 'OLDER, SAVED HERE (server)';
  String get olderSavedThisDevice => 'OLDER, SAVED HERE (this device)';

  String get unsyncedTitle => 'Unsynced records';
  String get noSyncYet => 'No sync attempt yet';
  String get syncHint => 'Records are sent automatically; you can also press Retry now.';
  String lastSync(String time) => 'Last sync: $time';
  String syncFailedSummary(int synced, int failed, String error) => '$synced synced, $failed failed ($error)';
  String syncOkSummary(int synced, int conflicts) => '$synced synced, no errors${conflicts > 0 ? ', $conflicts conflict(s) resolved' : ''}';
  String get retryNow => 'Retry now';
  String get mockServerOnline => 'Mock server online';
  String get mockServerHint => 'Turn off to test failed syncs and retries';
  String waitingToSync(int count) => 'Waiting to sync ($count)';
  String get everythingSynced => 'Everything is synced.';
  String recentlySynced(int count) => 'Recently synced ($count)';
  String get nothingSyncedYet => 'Nothing has been synced yet.';
  String syncedOn(String time) => 'Synced $time';
  String queuedAttempts(String time, int attempts) => 'Queued $time  |  Attempts: $attempts';
  String lastErrorLabel(String error) => 'Last error: $error';
  String nextRetry(String time) => 'Next automatic retry: $time';
  String get retriesUsedUp => 'Automatic retries used up. Press Retry now.';
  String get statusFailed => 'Failed';
  String get statusPending => 'Pending';
  String visitOnDate(String date) => 'Visit on $date';
  String get errorNoInternet => 'No internet connection';
  String get errorRejected => 'Rejected by server';
  String get errorTimeout => 'The server took too long to answer';

  String get nothingToSync => 'Nothing to sync.';
  String syncFailedSnack(int synced, int failed, String error) => '$synced synced, $failed failed: $error. Failed records stay queued.';
  String recordsSynced(int count) => count == 1 ? '1 record synced.' : '$count records synced.';
  String conflictsResolvedNote(int count) => ' $count conflict(s) resolved: the newer edit was kept and the older version was saved in the conflict log.';
}
