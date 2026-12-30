// The conflict log: every resolved conflict with the version that was kept and
// the older version that was saved here. Text is localised.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/conflict_record.dart';
import '../models/household.dart';
import '../providers/conflict_log_provider.dart';

class ConflictLogScreen extends ConsumerWidget {
  /// Show only this household's conflicts; null shows all of them.
  final String? householdId;

  const ConflictLogScreen({super.key, this.householdId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final id = householdId;
    final records = id == null
        ? ref.watch(conflictLogProvider)
        : ref.watch(conflictsForHouseholdProvider(id));

    return Scaffold(
      appBar: AppBar(title: Text(s.conflictLogTitle)),
      body: records.isEmpty
          ? Center(
              child: Text(s.noConflicts,
                  style: const TextStyle(color: Color(0xFF6B7785))),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: records.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _ConflictTile(record: records[index]),
            ),
    );
  }
}

class _ConflictTile extends StatelessWidget {
  final ConflictRecord record;

  const _ConflictTile({required this.record});

  Widget _version(AppStrings s, String title, Household h, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
        Text('${h.name}, ${h.address}'),
        Text(
          s.editedOn(h.updatedAt),
          style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
        ),
      ],
    );
  }

  String _reason(AppStrings s) {
    if (record.kept.editedAt.isAtSameMomentAs(record.discarded.editedAt)) {
      return s.reasonTie;
    }
    return record.winner == ConflictWinner.local
        ? s.reasonLocalNewer
        : s.reasonServerNewer;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final keptLocal = record.winner == ConflictWinner.local;
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.resolvedAt(s.formatDateTime(record.resolvedAt)),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(_reason(s),
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785))),
            const SizedBox(height: 8),
            _version(
              s,
              keptLocal ? s.keptThisDevice : s.keptServer,
              record.kept,
              const Color(0xFF2E7D32),
            ),
            const SizedBox(height: 8),
            _version(
              s,
              keptLocal ? s.olderSavedServer : s.olderSavedThisDevice,
              record.discarded,
              const Color(0xFFEF6C00),
            ),
          ],
        ),
      ),
    );
  }
}
