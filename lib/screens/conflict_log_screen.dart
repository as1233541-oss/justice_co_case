// The conflict log: every resolved conflict with the version that was kept and
// the older version that was saved here.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/conflict_record.dart';
import '../models/household.dart';
import '../providers/conflict_log_provider.dart';
import '../utils/date_format.dart';

class ConflictLogScreen extends ConsumerWidget {
  /// Show only this household's conflicts; null shows all of them.
  final String? householdId;

  const ConflictLogScreen({super.key, this.householdId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = householdId;
    final records = id == null
        ? ref.watch(conflictLogProvider)
        : ref.watch(conflictsForHouseholdProvider(id));

    return Scaffold(
      appBar: AppBar(title: const Text('Conflict log')),
      body: records.isEmpty
          ? const Center(
              child: Text('No conflicts so far.',
                  style: TextStyle(color: Color(0xFF6B7785))),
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

  Widget _version(String title, Household h, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: color)),
        Text('${h.name}, ${h.address}'),
        Text(
          'Edited ${h.updatedAt == null ? 'at an unknown time' : formatDateTime(h.updatedAt!)}',
          style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final keptLocal = record.winner == ConflictWinner.local;
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resolved ${formatDateTime(record.resolvedAt)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(record.reason,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785))),
            const SizedBox(height: 8),
            _version(
              keptLocal ? 'KEPT (this device)' : 'KEPT (server / other device)',
              record.kept,
              const Color(0xFF2E7D32),
            ),
            const SizedBox(height: 8),
            _version(
              keptLocal ? 'OLDER, SAVED HERE (server)' : 'OLDER, SAVED HERE (this device)',
              record.discarded,
              const Color(0xFFEF6C00),
            ),
          ],
        ),
      ),
    );
  }
}
