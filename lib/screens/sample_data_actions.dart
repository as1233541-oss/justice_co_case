// Temporary test buttons so the dashboard has real data to count.
// Remove this widget once households and visits are created elsewhere.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sample_data.dart';
import '../models/household.dart';
import '../models/visit.dart';
import '../providers/household_provider.dart';
import '../providers/sync_status_provider.dart';
import '../providers/visit_provider.dart';

class SampleDataActions extends ConsumerWidget {
  const SampleDataActions({super.key});

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Generate sample data'),
          onPressed: () async {
            final households = SampleData.households();
            await ref.read(householdProvider.notifier).addAll(households);
            await ref.read(visitProvider.notifier).addAll(
                  SampleData.visits(households, now: DateTime.now()),
                );
          },
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.add_home_outlined),
          label: const Text('Add sample household'),
          onPressed: () {
            final count = ref.read(householdProvider).length + 1;
            ref.read(householdProvider.notifier).add(Household(
                  id: _newId(),
                  name: 'Household $count',
                  address: 'Sample address $count',
                ));
          },
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.directions_walk),
          label: const Text('Add sample visit'),
          onPressed: () {
            final households = ref.read(householdProvider);
            if (households.isEmpty) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Add a household first.')),
                );
              return;
            }
            ref.read(visitProvider.notifier).add(Visit(
                  id: _newId(),
                  householdId: households.last.id,
                  visitedAt: DateTime.now(),
                  synced: false,
                ));
          },
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.cloud_upload_outlined),
          label: const Text('Add pending upload'),
          onPressed: () => ref
              .read(syncStatusProvider.notifier)
              .enqueue('record-${DateTime.now().microsecondsSinceEpoch}'),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.sync),
          label: const Text('Mark all synced'),
          onPressed: () => ref.read(visitProvider.notifier).markAllSynced(),
        ),
      ],
    );
  }
}
