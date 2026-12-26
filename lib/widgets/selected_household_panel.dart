// The household details panel: details, edit button, conflict notice, visits,
// and a small mock-server section for trying the conflict rule. It reads
// everything from providers, so it needs no state of its own.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake_sync_api.dart';
import '../models/household.dart';
import '../models/visit.dart';
import '../providers/case_list_provider.dart';
import '../providers/household_editor_provider.dart';
import '../providers/sync_queue_provider.dart';
import '../providers/visit_provider.dart';
import '../utils/date_format.dart';
import 'conflict_notice.dart';

class SelectedHouseholdPanel extends ConsumerWidget {
  const SelectedHouseholdPanel({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, Household household) async {
    final name = TextEditingController(text: household.name);
    final address = TextEditingController(text: household.address);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit household'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: address,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final newName = name.text.trim();
    final newAddress = address.text.trim();
    if (saved == true && newName.isNotEmpty && newAddress.isNotEmpty) {
      await ref
          .read(householdEditorProvider)
          .edit(household, name: newName, address: newAddress);
    }
  }

  /// Puts a different version of this household on the mock server, as if
  /// another device had edited and synced it.
  void _simulateOtherDevice(
    BuildContext context,
    WidgetRef ref,
    Household household, {
    required bool newer,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final api = ref.read(syncApiProvider);
    if (api is! FakeSyncApi) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Only available with the mock server.')),
      );
      return;
    }
    api.setServerHousehold(household.copyWith(
      name: '${household.name} (${newer ? 'other device' : 'older edit'})',
      updatedAt: newer
          ? ref.read(clockProvider)().add(const Duration(minutes: 1))
          : household.editedAt.subtract(const Duration(hours: 1)),
    ));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(
          'The mock server now holds ${newer ? 'a newer' : 'an older'} version '
          'edited on another device. Edit this household here, then sync.',
        ),
      ));
  }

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
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Edit household',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(context, ref, household),
              ),
              IconButton(
                tooltip: 'Clear selection',
                icon: const Icon(Icons.close),
                onPressed: () =>
                    ref.read(selectedHouseholdIdProvider.notifier).clear(),
              ),
            ],
          ),
          Text(household.address, style: const TextStyle(color: Color(0xFF6B7785))),
          if (household.updatedAt != null)
            Text(
              'Last edited ${formatDateTime(household.updatedAt!)}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
            ),
          const SizedBox(height: 12),
          HouseholdConflictNotice(householdId: household.id),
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
          const Divider(height: 28),
          const Text('Mock server (for trying the conflict rule)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () =>
                    _simulateOtherDevice(context, ref, household, newer: true),
                child: const Text('Other device edited it (newer)'),
              ),
              TextButton(
                onPressed: () =>
                    _simulateOtherDevice(context, ref, household, newer: false),
                child: const Text('Other device edited it (older)'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
