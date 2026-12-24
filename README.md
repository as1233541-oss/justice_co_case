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
`HttpSyncApi` (`lib/data/sync_api.dart`) posts each record as JSON to
`https://jsonplaceholder.typicode.com/posts`, a free test API that accepts any JSON.
With the network off the request fails and the record stays queued. `FakeSyncApi`
(`lib/data/fake_sync_api.dart`) has the same interface with switches for "offline"
and "reject this id"; the unit tests use it. "Generate sample data" queues about 30
records, which are then sent to the test API.

### Worker flow to try
1. Dashboard: press **Generate sample data** (or open a household in the case list and press **Add visit**).
2. Turn on airplane mode and add a visit. The banner count goes up; open it: the visit is listed as pending, then failed with "No internet connection" and a next retry time.
3. Turn airplane mode off and press **Retry now**: the record moves to "Recently synced" with a timestamp, and the last sync result updates.

### Sync queue tests
`test/sync_queue_test.dart` covers: saved households and visits are queued as pending,
already-synced visits are not queued, records saved earlier are queued at start-up,
deleting an unsynced household removes it, queue order, sending in order with a sync
timestamp, a failed send keeps the record with its error and next retry time, the queue
survives a restart, a dead network stops the run, a rejected record does not block the
others, one run at a time, the backoff values (2, 4, 8, 16, 30, 30 s), skipping a record
until its retry time, the Retry button ignoring the wait, the limit of automatic attempts,
and a timer-driven retry that ends in `synced`.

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
Run on 2026-12-24 with Flutter 3.27.4 • channel stable • https://github.com/flutter/flutter.git (`flutter test`).
Result: **ALL TESTS PASSED** (exit code 0).
Full log: `docs/test_output.txt`.

```text
00:00 +0: loading /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart
00:00 +0: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: sample data is generated the same way every time
00:00 +1: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: sample data covers every case the filters need
00:00 +2: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: loading households and visits providers start from what is saved in Hive
00:00 +3: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: loading households and visits every household appears with its visit summary
00:00 +4: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list no filter shows every household, sorted by name
00:00 +5: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list "Visited today" shows only households visited today
00:00 +6: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list "Not visited today" shows the rest
00:00 +7: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list "Pending sync" shows households with an unsynced visit
00:00 +8: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list search matches name or address, ignoring capital letters
00:00 +9: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list a filter and a search work together
00:00 +10: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list reset brings back the full list
00:00 +11: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household nothing is selected at first
00:00 +12: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household selecting a household exposes it and its visits, newest first
00:00 +13: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household selecting another household replaces the selection
00:00 +14: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household clear removes the selection
00:00 +15: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household deleting the selected household clears the selection
00:00 +16: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: changes show up in the list adding a visit updates the household summary
00:00 +17: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: saving adds records to the queue as pending a saved household is queued as pending
00:00 +18: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: saving adds records to the queue as pending a saved visit is queued as pending
00:00 +19: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: saving adds records to the queue as pending a visit that is already marked synced is not queued
00:01 +20: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: saving adds records to the queue as pending records saved before the queue existed are queued at start-up
00:01 +21: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: saving adds records to the queue as pending deleting an unsynced household removes it from the queue
00:01 +22: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: queue order records are queued in the order they were saved
00:01 +23: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: queue order records are sent in that order and marked synced with a timestamp
00:01 +24: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: failure handling a failed send keeps the record queued with its error and next retry time
00:01 +25: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: failure handling the queue survives a restart
00:01 +26: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: failure handling a dead network stops the run, so the other records are not tried
00:01 +27: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: failure handling a record the server rejects does not block the others
00:01 +28: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: failure handling only one sync run happens at a time
00:01 +29: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: retry with backoff the wait doubles after each failure and is capped
00:01 +30: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: retry with backoff an automatic run skips a record until its retry time has come
00:01 +31: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: retry with backoff the Retry button ignores the wait
00:01 +32: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: retry with backoff after the maximum automatic attempts only the Retry button tries again
00:01 +33: /home/runner/work/justice_co_case/justice_co_case/test/widget_test.dart: adding a household updates the provider state
00:01 +34: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: retry with backoff a timer retries a failed record by itself and it ends up synced
00:01 +35: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: retry with backoff a timer retries a failed record by itself and it ends up synced
00:01 +36: /home/runner/work/justice_co_case/justice_co_case/test/sync_queue_test.dart: retry with backoff a timer retries a failed record by itself and it ends up synced
00:02 +37: /home/runner/work/justice_co_case/justice_co_case/test/dashboard_stats_provider_test.dart: dashboard counts come from the household and visit lists
00:02 +38: All tests passed!
```
<!-- tests:end -->

## Project structure
```
lib/
├── main.dart                     Hive boxes + ProviderScope
├── models/                       household, visit, case_item
├── repositories/                 Hive read/write (only providers call them)
├── services/sync_service.dart    the sync queue: sending, retry with backoff
├── data/                         sample_data, sync_api (HTTP), fake_sync_api
├── providers/                    household, visit, case_list, dashboard_stats, sync_queue
├── screens/                      dashboard, case_list_screen, unsynced_records_screen, sample_data_actions
├── widgets/                      case_tile, selected_household_panel, sync_status_widget
└── utils/date_format.dart
test/                             unit tests
tool/capture_test_output.dart     writes the test output into this README
.github/workflows/tests.yml       runs the tests on GitHub
```
