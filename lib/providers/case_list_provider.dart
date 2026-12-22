// State of the case list, all in providers (none is kept in a widget):
//   householdProvider / visitProvider   the Hive-backed lists (see their files)
//   caseFilterProvider                  which filter chip and search text are active
//   selectedHouseholdIdProvider         which household is selected
//   caseItemsProvider                   derived: every household with its visit summary
//   filteredCasesProvider               derived: the rows the list shows
//   selectedHouseholdProvider           derived: the selected Household (or null)
//   selectedVisitsProvider              derived: its visits, newest first
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/case_item.dart';
import '../models/household.dart';
import '../models/visit.dart';
import 'household_provider.dart';
import 'visit_provider.dart';

enum CaseStatusFilter {
  all('All'),
  visitedToday('Visited today'),
  notVisitedToday('Not visited today'),
  pendingSync('Pending sync');

  final String label;
  const CaseStatusFilter(this.label);
}

class CaseFilterState {
  final CaseStatusFilter status;
  final String query;

  const CaseFilterState({this.status = CaseStatusFilter.all, this.query = ''});

  CaseFilterState copyWith({CaseStatusFilter? status, String? query}) =>
      CaseFilterState(status: status ?? this.status, query: query ?? this.query);
}

class CaseFilterNotifier extends StateNotifier<CaseFilterState> {
  CaseFilterNotifier() : super(const CaseFilterState());

  void setStatus(CaseStatusFilter status) =>
      state = state.copyWith(status: status);

  void setQuery(String query) => state = state.copyWith(query: query);

  void reset() => state = const CaseFilterState();
}

final caseFilterProvider =
    StateNotifierProvider<CaseFilterNotifier, CaseFilterState>(
  (ref) => CaseFilterNotifier(),
);

class SelectedHouseholdNotifier extends StateNotifier<String?> {
  SelectedHouseholdNotifier() : super(null);

  void select(String householdId) => state = householdId;

  void clear() => state = null;
}

final selectedHouseholdIdProvider =
    StateNotifierProvider<SelectedHouseholdNotifier, String?>(
  (ref) => SelectedHouseholdNotifier(),
);

/// What "now" is. Tests replace it with a fixed time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final caseItemsProvider = Provider<List<CaseItem>>((ref) {
  final households = ref.watch(householdProvider);
  final visits = ref.watch(visitProvider);
  final now = ref.watch(clockProvider)();

  final byHousehold = <String, List<Visit>>{};
  for (final visit in visits) {
    byHousehold.putIfAbsent(visit.householdId, () => []).add(visit);
  }
  return [
    for (final household in households)
      CaseItem.from(household, byHousehold[household.id] ?? const [], now),
  ];
});

final filteredCasesProvider = Provider<List<CaseItem>>((ref) {
  final items = ref.watch(caseItemsProvider);
  final filter = ref.watch(caseFilterProvider);
  final query = filter.query.trim().toLowerCase();

  final result = items.where((item) {
    final statusOk = switch (filter.status) {
      CaseStatusFilter.all => true,
      CaseStatusFilter.visitedToday => item.visitedToday,
      CaseStatusFilter.notVisitedToday => !item.visitedToday,
      CaseStatusFilter.pendingSync => item.pendingSyncCount > 0,
    };
    final queryOk = query.isEmpty ||
        item.household.name.toLowerCase().contains(query) ||
        item.household.address.toLowerCase().contains(query);
    return statusOk && queryOk;
  }).toList()
    ..sort((a, b) {
      final byName = a.household.name
          .toLowerCase()
          .compareTo(b.household.name.toLowerCase());
      return byName != 0 ? byName : a.household.id.compareTo(b.household.id);
    });
  return result;
});

final selectedHouseholdProvider = Provider<Household?>((ref) {
  final id = ref.watch(selectedHouseholdIdProvider);
  if (id == null) return null;
  for (final household in ref.watch(householdProvider)) {
    if (household.id == id) return household;
  }
  return null; // the household was deleted
});

final selectedVisitsProvider = Provider<List<Visit>>((ref) {
  final household = ref.watch(selectedHouseholdProvider);
  if (household == null) return const [];
  return ref
      .watch(visitProvider)
      .where((v) => v.householdId == household.id)
      .toList()
    ..sort((a, b) => b.visitedAt.compareTo(a.visitedAt));
});
