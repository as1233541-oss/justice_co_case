// Details of the selected household and its visits. It reads the selection
// from providers, so it needs no state of its own.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/visit.dart';
import '../providers/case_list_provider.dart';
import '../providers/visit_provider.dart';
import '../utils/date_format.dart';

class SelectedHouseholdPanel extends ConsumerWidget {
  const SelectedHouseholdPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final household = ref.watch(selectedHouseholdProvider);
    final visits = ref.watch(selectedVisitsProvider);

    if (household == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Select a household to see its visits.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF6B7785)),
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(12),
      color: Colors.white,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  household.name,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Clear selection',
                icon: const Icon(Icons.close),
                onPressed: () =>
                    ref.read(selectedHouseholdIdProvider.notifier).clear(),
              ),
            ],
          ),
          Text(household.address,
              style: const TextStyle(color: Color(0xFF6B7785))),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add visit'),
            onPressed: () => ref.read(visitProvider.notifier).add(Visit(
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  householdId: household.id,
                  visitedAt: DateTime.now(),
                  synced: false,
                )),
          ),
          const SizedBox(height: 16),
          Text('Visits (${visits.length})',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (visits.isEmpty) const Text('No visits yet.'),
          for (final visit in visits)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(formatDateTime(visit.visitedAt))),
                  Icon(
                    visit.synced ? Icons.check_circle_outline : Icons.schedule,
                    size: 16,
                    color: visit.synced
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFEF6C00),
                  ),
                  const SizedBox(width: 4),
                  Text(visit.synced ? 'Synced' : 'Pending sync',
                      style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
