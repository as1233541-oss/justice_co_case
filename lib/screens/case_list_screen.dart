// Case list: households with their visit summary, a search box, filter chips
// and a selected-household panel. Every piece of state comes from a Riverpod
// provider; this screen is a ConsumerWidget with no local widget state.
// All text comes from AppStrings, and the layout flips to right-to-left in Urdu.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../providers/case_list_provider.dart';
import '../providers/household_provider.dart';
import '../widgets/case_tile.dart';
import '../widgets/selected_household_panel.dart';

String _filterLabel(AppStrings s, CaseStatusFilter filter) => switch (filter) {
      CaseStatusFilter.all => s.filterAll,
      CaseStatusFilter.visitedToday => s.filterVisitedToday,
      CaseStatusFilter.notVisitedToday => s.filterNotVisitedToday,
      CaseStatusFilter.pendingSync => s.filterPendingSync,
    };

class CaseListScreen extends ConsumerWidget {
  const CaseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final cases = ref.watch(filteredCasesProvider);
    final filter = ref.watch(caseFilterProvider);
    final selectedId = ref.watch(selectedHouseholdIdProvider);
    final total = ref.watch(householdProvider).length;
    final filterNotifier = ref.read(caseFilterProvider.notifier);
    final selection = ref.read(selectedHouseholdIdProvider.notifier);

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: filter.query,
            onChanged: filterNotifier.setQuery,
            decoration: InputDecoration(
              hintText: s.searchHint,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in CaseStatusFilter.values)
                ChoiceChip(
                  label: Text(_filterLabel(s, status)),
                  selected: filter.status == status,
                  onSelected: (_) => filterNotifier.setStatus(status),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.householdsShown(cases.length, total),
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785)),
          ),
        ],
      ),
    );

    final list = cases.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                total == 0 ? s.noHouseholdsYet : s.noMatches,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF6B7785)),
              ),
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: cases.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = cases[index];
              return CaseTile(
                item: item,
                selected: item.household.id == selectedId,
                onTap: () => selection.select(item.household.id),
              );
            },
          );

    return Scaffold(
      appBar: AppBar(title: Text(s.caseListTitle)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Wide screens: list on the left, selected household on the right
          // (the other way round in right-to-left languages).
          if (constraints.maxWidth >= 720) {
            return Row(
              children: [
                Expanded(child: Column(children: [header, Expanded(child: list)])),
                const SizedBox(width: 360, child: SelectedHouseholdPanel()),
              ],
            );
          }
          // Phones: the panel appears under the list once a household is selected.
          return Column(
            children: [
              header,
              Expanded(child: list),
              if (selectedId != null)
                const SizedBox(height: 300, child: SelectedHouseholdPanel()),
            ],
          );
        },
      ),
    );
  }
}
