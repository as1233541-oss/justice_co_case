# Supervisor Dashboard: case list on Riverpod

A Flutter app for field supervisors. It shows a dashboard (total households, visits
today, pending sync) and a **case list** of households with their visits, a search
box, filter chips and a selected-household panel. Households and visits are saved in
Hive, and every piece of screen state lives in Riverpod providers.

## Sample data
**All data in the app and in the tests is generated sample data.** It comes from
`lib/data/sample_data.dart`: made-up family names and street names, a fixed random
seed, so the same call always returns the same households and visits. No real people
or real addresses are used. In the app, press "Generate sample data" on the dashboard
to fill the Hive cache.

## Why Riverpod instead of setState
- The case list, the dashboard and the selected-household panel all need the same
  households and visits. With `setState` each screen would keep its own copy, or the
  data would be passed down through constructors.
- Filter, search and selection are rules, not drawing. In providers they can be tested
  with plain unit tests, with no widgets.
- Derived values (the visit summary of each household, the filtered list) recompute
  by themselves when the data or the filter changes, so they cannot go out of date.
- The cached Hive data stays the single source of truth: the providers read it at
  start-up and write every change back.
- Cost: one more dependency and a small learning curve (`ref.watch` to rebuild on
  change, `ref.read` inside button handlers).

## State and who owns it
| State the case list needs | Provider that owns it |
|---|---|
| list of households | `householdProvider` |
| list of visits | `visitProvider` |
| active filter chip and search text | `caseFilterProvider` |
| selected household id | `selectedHouseholdIdProvider` |
| each household with its visit summary | `caseItemsProvider` (derived) |
| rows shown in the list | `filteredCasesProvider` (derived) |
| selected household | `selectedHouseholdProvider` (derived) |
| visits of the selected household | `selectedVisitsProvider` (derived) |

Nothing is left in `setState`: `lib/screens/case_list_screen.dart` and the widgets it
uses (`case_tile.dart`, `selected_household_panel.dart`) have no `setState`.

## Providers
| Provider | Type | Holds | Used by |
|---|---|---|---|
| `householdBoxProvider`, `visitBoxProvider` | `Provider<Box<String>>` | the open Hive boxes (set in `main.dart`, replaced in tests) | the repositories |
| `householdProvider` | `StateNotifierProvider<HouseholdNotifier, List<Household>>` | all households, loaded from Hive at start; `add`, `addAll`, `update`, `remove` also write to Hive | case list, dashboard |
| `visitProvider` | `StateNotifierProvider<VisitNotifier, List<Visit>>` | all visits, loaded from Hive; `add`, `addAll`, `remove`, `markAllSynced` | case list, dashboard |
| `caseFilterProvider` | `StateNotifierProvider<CaseFilterNotifier, CaseFilterState>` | the status filter (All, Visited today, Not visited today, Pending sync) and the search text | case list screen |
| `selectedHouseholdIdProvider` | `StateNotifierProvider<SelectedHouseholdNotifier, String?>` | id of the selected household, or null | case list, details panel |
| `clockProvider` | `Provider<DateTime Function()>` | what "today" is (replaced by a fixed time in tests) | `caseItemsProvider` |
| `caseItemsProvider` | `Provider<List<CaseItem>>` | every household with visit count, last visit, pending count, visited today | `filteredCasesProvider` |
| `filteredCasesProvider` | `Provider<List<CaseItem>>` | the rows after filter and search, sorted by name | case list screen |
| `selectedHouseholdProvider` | `Provider<Household?>` | the selected household (null if none or deleted) | details panel |
| `selectedVisitsProvider` | `Provider<List<Visit>>` | its visits, newest first | details panel |
| `dashboardStatsProvider` | `Provider<DashboardStats>` | dashboard counts | dashboard |

Widgets use `ref.watch(...)` in `build` to redraw when a provider changes, and
`ref.read(...notifier)` inside button handlers to change state.

## Conflict rule (Task 3)
### The rule in plain words
1. A household has an `updatedAt` time that is set every time it is edited.
2. When a household is synced and the server already holds a **different version** of it (a different name or address) that **this device did not sync itself**, compare the two `updatedAt` times. A normal later edit of the version this device already synced is not a conflict: each upload says which version it was based on, and the server only reports a conflict when its version is another one.
3. The version with the **later `updatedAt` is kept**. It becomes the household's value on the phone and on the server.
4. The **older version is not thrown away**: it is saved in the **conflict log** (Hive box `conflict_log`) together with the time the conflict was resolved.
5. Special cases: same name and address means there is no conflict and nothing is logged. Exactly the same `updatedAt` but different content: the server version is kept and the local one is logged. A version with no `updatedAt` counts as the oldest.

Only households can conflict; visits are never edited.

| Situation | Kept | Saved in the conflict log | Household on the phone |
|---|---|---|---|
| local edit newer than the server version | local | the server version | unchanged |
| server version newer | server | the local version | replaced by the server version |
| same time, different content | server | the local version | replaced by the server version |
| a later edit of the version this device already synced | not a conflict | nothing | unchanged |
| same name and address | not a conflict | nothing | unchanged |
| the server has no copy | not a conflict | nothing | unchanged |

### Where it is in the code
| Step | Code |
|---|---|
| the rule | `ConflictRule.isConflict` and `ConflictRule.resolve` in `lib/services/conflict_rule.dart` |
| which version an edit is based on | `SyncQueueItem.syncedVersion` (the `updatedAt` this device last synced) is sent as `baseUpdatedAt` with every upload |
| the sync compares versions | `SyncQueueNotifier.syncNow` in `lib/services/sync_service.dart`: when the server's answer contains a different version of a household, it calls the resolver |
| apply and log | `ConflictResolver.resolve` in `lib/services/conflict_resolver.dart`: it saves the log entry first (so the older version is safe), then writes the server version into the household if the server won |
| the conflict log | `ConflictRecord` (kept version, discarded version, winner, reason, time, dismissed) in `lib/models/conflict_record.dart`; `ConflictLogRepository` saves it in Hive; `conflictLogProvider` exposes it |
| the notice | `HouseholdConflictNotice` on the household details panel (`lib/widgets/conflict_notice.dart`) with "Dismiss" and "View log" (`ConflictLogScreen`) |
| editing | the edit button on the panel calls `householdEditorProvider`, which sets `updatedAt` and queues the household again |
| the mock server | `FakeSyncApi` keeps the versions it receives and applies the same rule |

### Try it
1. Dashboard: **Generate sample data**, open the case list, select a household, and let it sync (or press Retry now on the unsynced records screen).
2. On the household panel press the **edit** icon and change the name. The household is queued again.
3. In the **Mock server** section of the panel press **Other device edited it (newer)**. The mock server now holds a newer version.
4. Open the dashboard banner and press **Retry now**. The newer server version is kept, the panel shows **Conflict resolved** with the kept and the older version, and the older version is in the conflict log. Repeat with **(older)** to see the local edit win.

### Conflict tests
`test/conflict_test.dart` covers: the newer-wins rule both ways, the tie, a missing `updatedAt`, what counts as a conflict; the log (both versions saved, winner and time, saved in Hive and still there after a restart, the notice per household, dismissing keeps the entry); and the full sync of a household edited on two devices (newer server edit wins and the local edit is logged, newer local edit wins and the server version is logged, no conflict without a server copy or with the same content, an edited household is queued again).

## Sync queue (Task 2)
Every household and visit that is saved is added to a sync queue and stays **pending**
until the server accepts it. A failed send never removes the record from the queue.

### A queue item
| Field | Meaning |
|---|---|
| `id`, `recordId`, `type` | which record it is (`household:h001`, `visit:v0001`) and whether it is a household or a visit |
| `status` | `pending` (not tried yet), `failed` (the last try failed, it will be retried), `synced` |
| `attempts` | how many times it was sent |
| `lastError` | why the last try failed, for example "No internet connection" |
| `createdAt`, `lastAttemptAt`, `nextAttemptAt`, `syncedAt` | timestamps; `nextAttemptAt` is when the automatic retry is due |
| `seq` | position in the queue, oldest first |

The queue is saved in the Hive box `sync_queue`, so it survives an app restart.

### How it works
1. **Saving queues the record.** `syncQueueProvider` listens to `householdProvider` and `visitProvider`. When a household or visit is saved, a `pending` item is appended. A visit that is already marked synced is not queued. Records saved before the queue existed are queued when the app starts.
2. **Sending** (`SyncQueueNotifier.syncNow` in `lib/services/sync_service.dart`) goes through the queue oldest first, so a household is always sent before the visits saved after it. On success the item becomes `synced` with a timestamp, and a visit's own `synced` flag is set too (so the dashboard "Pending Sync" card follows). On failure the item becomes `failed` with the error, the attempt count and the next retry time.
3. **A dead network stops the run** right away, so the other records are not tried (no time-out per record). If the server rejects one record, the others are still sent.
4. **Retry with backoff.** After the n-th failure the wait is 2 s x 2^(n-1), at most 30 s: 2, 4, 8, 16, 30 s. A timer retries by itself, up to 5 attempts per record; after that only **Retry now** tries again. **Retry now** ignores the wait. Only one sync run happens at a time.
5. **Unsynced records screen** (`lib/screens/unsynced_records_screen.dart`, opened by tapping the grey "Pending uploads" banner on the dashboard): the result and time of the last sync, a **Retry now** button, every waiting record with its status, attempts, last error and next retry time, and the recently synced records with their sync time. The banner also has a **Retry Sync** button.

### The endpoint
The default endpoint is the **in-app mock server** `FakeSyncApi` (`lib/data/fake_sync_api.dart`). It keeps the households and visits it receives, so a household can already exist on the "server" in a different version, which is what a conflict needs. On the unsynced records screen the **Mock server online** switch makes uploads fail like a dead network, to try failed syncs and retries. `HttpSyncApi` (`lib/data/sync_api.dart`) is the same interface posting to the free test API `jsonplaceholder.typicode.com`; put it in `syncApiProvider` to use the real network (then airplane mode makes syncs fail). It keeps no versions, so it never reports a conflict. The unit tests use `FakeSyncApi` too. "Generate sample data" queues about 30 records, which are sent to the mock server.

### Worker flow to try
1. Dashboard: press **Generate sample data** (or select a household in the case list and press **Add visit**).
2. Open the grey "Pending uploads" banner and switch **Mock server online** off. Add a visit: it appears as pending, then failed with "No internet connection" and a next retry time.
3. Switch the server on again and press **Retry now**: the record moves to "Recently synced" with a timestamp, and the last sync result updates.

### Sync queue tests
`test/sync_queue_test.dart` covers: saved households and visits are queued as pending,
already-synced visits are not queued, records saved earlier are queued at start-up,
deleting an unsynced household removes it, queue order, sending in order with a sync
timestamp, a failed send keeps the record with its error and next retry time, the queue
survives a restart, a dead network stops the run, a rejected record does not block the
others, one run at a time, the backoff values (2, 4, 8, 16, 30, 30 s), skipping a record
until its retry time, the Retry button ignoring the wait, the limit of automatic attempts,
and a timer-driven retry that ends in `synced`.

## Localisation: English and Urdu (Task 4)
The app opens in English. In **Settings** (gear icon on the dashboard) the worker picks
**English** or **اردو**; all labels change at once, the layout flips to right-to-left in
Urdu, and the choice is saved in Hive, so it is still there after a restart. All data in
the app and in the tests is generated sample data.

### The localisation files
| File | What it is |
|---|---|
| `lib/l10n/app_strings.dart` | `AppStrings`: the list of every visible string (one member each), the delegate, the supported locales, and the date formatting shared by both languages |
| `lib/l10n/app_strings_en.dart` | the English text for every member |
| `lib/l10n/app_strings_ur.dart` | the Urdu text for every member |
| `lib/providers/language_provider.dart` | `languageProvider`: the current `Locale` ("en" or "ur"), started from the saved choice and saved on every change |
| `lib/repositories/settings_repository.dart` | reads and writes the choice in the Hive box `settings` (key `language`) |
| `lib/screens/settings_screen.dart` | the language switch (English / اردو) |
| `tool/check_strings.py` | checks without a compiler that English, Urdu and the screens agree |

How it works: `main.dart` gives `MaterialApp` the `locale` from `languageProvider`, our
delegate (`AppStrings.delegate`) and the Flutter ones (`GlobalMaterialLocalizations`,
`GlobalWidgetsLocalizations`, `GlobalCupertinoLocalizations`, from `flutter_localizations`).
For Urdu, Flutter sets the text direction to right-to-left, so `Row`, `ListView`, icons and
text alignment flip by themselves. Screens read text with `final s = AppStrings.of(context);`
and then `s.caseListTitle`, `s.visitsCount(3)` and so on.

### How to add a new string
1. Add one member to `AppStrings` in `lib/l10n/app_strings.dart`, for example `String get exportButton;` (or `String exportedCount(int count);` for text with a number).
2. Add the English text in `app_strings_en.dart`: `String get exportButton => 'Export';`
3. Add the Urdu text in `app_strings_ur.dart`: `String get exportButton => 'ایکسپورٹ';`
4. Use it: `Text(AppStrings.of(context).exportButton)`.

If step 2 or 3 is forgotten the app does not compile. `python3 tool/check_strings.py` lists
anything missing, and any `s.something` that does not exist.

### Right-to-left layout
- Layouts use widgets that follow the reading direction (`Row`, `Column` with `start`, `Wrap`), symmetric padding, and no hard-coded left or right.
- Chips, the counters on the case tiles and the filter bar sit in a `Wrap`, so longer Urdu words move to the next line instead of overflowing; long texts are in `Expanded`.
- The widget tests check the case list and the unsynced records screen in Urdu on a 320 dp wide phone with no overflow.

### What is not translated
Household names, addresses and the generated sample data stay as they are (they are data).
Error messages from the sync service are translated when they are one of the known ones
(no internet, rejected, time-out). Dates use Urdu month names and صبح / شام; numbers stay
in Western digits. The Urdu letters use the phone's own font.

### Localisation tests
- `test/localization_test.dart` (widget tests): the app opens in English and left to right; switching to Urdu in Settings changes the dashboard labels (Total Households, Visits Today, Pending Sync and the title) and flips to right to left; switching back; a saved Urdu choice is used at start-up; the case list labels (title, search hint, filter chips, count) and the household panel in English and Urdu; the unsynced records screen labels in both languages; no overflow at 320 dp.
- `test/language_provider_test.dart` (real Hive): English by default, the choice is saved, it is remembered after a restart, an unknown saved value falls back to English.
- `test/app_strings_test.dart`: Urdu and English dates, translated error messages, word forms for counts, and that key labels differ between the languages.

## Run
Requirements: Flutter 3.22 or newer.
```bash
flutter create .      # once: generates android/ and ios/
flutter pub get
dart tool/add_internet_permission.dart   # once: release builds need the INTERNET permission
flutter run
```
On the dashboard press **Generate sample data**, then open the list icon (top right) for
the case list.

## Tests
```bash
flutter test
```
`test/case_list_providers_test.dart` covers loading households and visits from Hive,
the visit summary, every filter, search, filter plus search, selecting and clearing a
household, deleting the selected household, and adding a visit. Expected values are
worked out from the raw sample data, not through the providers. The older tests cover
the household provider and the dashboard counts.

### Test output
<!-- tests:start -->
Run on 2026-12-30 with Flutter 3.27.4 • channel stable • https://github.com/flutter/flutter.git (`flutter test`).
Result: **SOME TESTS FAILED** (exit code 1).
Full log: `docs/test_output.txt`.

```text
  creator: Row ← Padding ← Listener ← RawGestureDetector ← GestureDetector ← Semantics ←
    DefaultSelectionStyle ← Builder ← MouseRegion ← Semantics ← _FocusInheritedScope ← Focus ← ⋯
  parentData: offset=Offset(16.0, 12.0) (can use size)
  constraints: BoxConstraints(0.0<=w<=264.0, 0.0<=h<=Infinity)
  size: Size(264.0, 727.0)
  direction: horizontal
  mainAxisAlignment: start
  mainAxisSize: max
  crossAxisAlignment: center
  textDirection: rtl
  verticalDirection: down
  spacing: 0.0
◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤
════════════════════════════════════════════════════════════════════════════════════════════════════
══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
The following TestFailure was thrown running a test:
Expected: exactly one matching candidate
  Actual: _TextWidgetFinder:<Found 0 widgets with text "غیر سنک شدہ ریکارڈ": []>
   Which: means none were found but one was expected

When the exception was thrown, this was the stack:
#4      main.<anonymous closure>.<anonymous closure> (file:///home/runner/work/justice_co_case/justice_co_case/test/localization_test.dart:188:7)
<asynchronous suspension>
#5      testWidgets.<anonymous closure>.<anonymous closure> (package:flutter_test/src/widget_tester.dart:189:15)
<asynchronous suspension>
#6      TestWidgetsFlutterBinding._runTestBody (package:flutter_test/src/binding.dart:1027:5)
<asynchronous suspension>
<asynchronous suspension>
(elided one frame from package:stack_trace)

This was caught by the test expectation on the following line:
  file:///home/runner/work/justice_co_case/justice_co_case/test/localization_test.dart line 188
The test description was:
  Urdu labels, right to left, no overflow on a 320 dp phone
════════════════════════════════════════════════════════════════════════════════════════════════════
══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
The following message was thrown:
Multiple exceptions (2) were detected during the running of the current test, and at least one was
unexpected.
════════════════════════════════════════════════════════════════════════════════════════════════════
00:05 +70 -5: /home/runner/work/justice_co_case/justice_co_case/test/localization_test.dart: unsynced records screen Urdu labels, right to left, no overflow on a 320 dp phone [E]
  Test failed. See exception logs above.
  The test description was: Urdu labels, right to left, no overflow on a 320 dp phone
  
00:05 +70 -5: Some tests failed.
```
<!-- tests:end -->

## Project structure
```
lib/
├── main.dart                     Hive boxes + ProviderScope
├── models/                       household, visit, case_item
├── l10n/                         app_strings (+ _en, _ur): every visible string
├── repositories/                 Hive read/write (only providers call them)
├── services/                     sync_service (queue, retry), conflict_rule, conflict_resolver
├── data/                         sample_data, sync_api (HTTP), fake_sync_api
├── providers/                    household, visit, case_list, dashboard_stats, sync_queue, conflict_log, household_editor, language
├── screens/                      dashboard, case_list_screen, unsynced_records_screen, conflict_log_screen, settings_screen, sample_data_actions
├── widgets/                      case_tile, selected_household_panel, sync_status_widget
test/                             unit tests
tool/capture_test_output.dart     writes the test output into this README
.github/workflows/tests.yml       runs the tests on GitHub
```
