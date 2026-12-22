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
Not captured yet. Push this project to GitHub: the "Tests" workflow runs `flutter test`
and writes the real output here. You can also run `dart tool/capture_test_output.dart`
on your own computer.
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
