// Small notice on the household details panel: a conflict was resolved, which
// version was kept, and where the older one is saved.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/conflict_record.dart';
import '../models/household.dart';
import '../providers/conflict_log_provider.dart';
import '../screens/conflict_log_screen.dart';
import '../utils/date_format.dart';

class HouseholdConflictNotice extends ConsumerWidget {
  final String householdId;

  const HouseholdConflictNotice({super.key, required this.householdId});

  String _describe(Household h) =>
      '"${h.name}, ${h.address}" (edited ${h.updatedAt == null ? 'at an unknown time' : formatDateTime(h.updatedAt!)})';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conflict = ref.watch(conflictNoticeProvider(householdId));
    if (conflict == null) return const SizedBox.shrink();

    final keptLocal = conflict.winner == ConflictWinner.local;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.merge_type, size: 18, color: Color(0xFF8A5A00)),
              SizedBox(width: 8),
              Text(
                'Conflict resolved',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Color(0xFF8A5A00)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${keptLocal ? 'The edit made on this device' : 'The edit from the other device'} '
            'was newer and was kept: ${_describe(conflict.kept)}.',
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'The older version ${_describe(conflict.discarded)} is saved in the conflict log.',
            style: const TextStyle(fontSize: 13),
          ),
          Row(
            children: [
              TextButton(
                onPressed: () =>
                    ref.read(conflictLogProvider.notifier).dismiss(conflict.id),
                child: const Text('Dismiss'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ConflictLogScreen(householdId: householdId),
                  ),
                ),
                child: const Text('View log'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
