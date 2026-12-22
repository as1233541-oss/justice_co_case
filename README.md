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

## Run
Requirements: Flutter 3.22 or newer.
```bash
flutter create .      # once: generates android/ and ios/
flutter pub get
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
the household provider, the dashboard counts and the sync status.

### Test output
<!-- tests:start -->
Run on 2026-12-22 with Flutter 3.27.4 • channel stable • https://github.com/flutter/flutter.git (`flutter test`).
Result: **ALL TESTS PASSED** (exit code 0).
Full log: `docs/test_output.txt`.

```text
00:00 +0: loading /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart
00:00 +0: /home/runner/work/justice_co_case/justice_co_case/test/dashboard_stats_provider_test.dart: dashboard counts come from the household and visit lists
00:00 +1: /home/runner/work/justice_co_case/justice_co_case/test/dashboard_stats_provider_test.dart: dashboard counts come from the household and visit lists
00:00 +2: /home/runner/work/justice_co_case/justice_co_case/test/dashboard_stats_provider_test.dart: dashboard counts come from the household and visit lists
00:00 +3: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: loading households and visits providers start from what is saved in Hive
00:00 +4: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: loading households and visits every household appears with its visit summary
00:00 +5: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list no filter shows every household, sorted by name
00:00 +6: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list "Visited today" shows only households visited today
00:00 +7: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list "Not visited today" shows the rest
00:00 +8: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list "Pending sync" shows households with an unsynced visit
00:00 +9: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list search matches name or address, ignoring capital letters
00:00 +10: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list a filter and a search work together
00:00 +11: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: filtering the list reset brings back the full list
00:00 +12: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household nothing is selected at first
00:00 +13: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household selecting a household exposes it and its visits, newest first
00:00 +14: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household selecting another household replaces the selection
00:00 +15: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household clear removes the selection
00:00 +16: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: selecting a household deleting the selected household clears the selection
00:00 +17: /home/runner/work/justice_co_case/justice_co_case/test/case_list_providers_test.dart: changes show up in the list adding a visit updates the household summary
00:00 +18: /home/runner/work/justice_co_case/justice_co_case/test/widget_test.dart: adding a household updates the provider state
00:00 +19: /home/runner/work/justice_co_case/justice_co_case/test/widget_test.dart: an added household is saved in Hive and reloaded later
00:00 +20: /home/runner/work/justice_co_case/justice_co_case/test/widget_test.dart: removing a household updates the state and Hive
00:00 +21: /home/runner/work/justice_co_case/justice_co_case/test/sync_status_test.dart: adding a fake record updates the pending count
00:00 +22: /home/runner/work/justice_co_case/justice_co_case/test/sync_status_test.dart: a record written straight into the Hive box is picked up
00:01 +23: /home/runner/work/justice_co_case/justice_co_case/test/sync_status_test.dart: Retry Sync moves pending records to synced and clears the queue
00:01 +24: /home/runner/work/justice_co_case/justice_co_case/test/sync_status_test.dart: Retry Sync with an empty queue moves nothing
00:01 +25: All tests passed!
```
<!-- tests:end -->

## Project structure
```
lib/
├── main.dart                     Hive boxes + ProviderScope
├── data/sample_data.dart         generated sample households and visits
├── models/                       household, visit, case_item
├── repositories/                 Hive read/write (only providers call them)
├── providers/                    household, visit, case_list, dashboard_stats, sync_status
├── screens/                      dashboard, case_list_screen, sample_data_actions
├── widgets/                      case_tile, selected_household_panel, sync_status_widget
└── utils/date_format.dart
test/                             unit tests
tool/capture_test_output.dart     writes the test output into this README
.github/workflows/tests.yml       runs the tests on GitHub
```
