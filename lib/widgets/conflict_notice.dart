// Small notice on the household details panel: a conflict was resolved, which
// version was kept, and where the older one is saved. Text is localised.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/conflict_record.dart';
import '../providers/conflict_log_provider.dart';
import '../screens/conflict_log_screen.dart';

class HouseholdConflictNotice extends ConsumerWidget {
  final String householdId;

  const HouseholdConflictNotice({super.key, required this.householdId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conflict = ref.watch(conflictNoticeProvider(householdId));
    if (conflict == null) return const SizedBox.shrink();

    final s = AppStrings.of(context);
    final kept = s.describeVersion(conflict.kept);
    final keptText = conflict.winner == ConflictWinner.local
        ? s.conflictKeptLocal(kept)
        : s.conflictKeptServer(kept);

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
          Row(
            children: [
              const Icon(Icons.merge_type, size: 18, color: Color(0xFF8A5A00)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.conflictResolved,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xFF8A5A00)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(keptText, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            s.conflictOlderSaved(s.describeVersion(conflict.discarded)),
            style: const TextStyle(fontSize: 13),
          ),
          Wrap(
            children: [
              TextButton(
                onPressed: () =>
                    ref.read(conflictLogProvider.notifier).dismiss(conflict.id),
                child: Text(s.dismiss),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ConflictLogScreen(householdId: householdId),
                  ),
                ),
                child: Text(s.viewLog),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
