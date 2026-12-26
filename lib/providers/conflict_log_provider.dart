// The conflict log (saved in Hive), the notice for one household, and the
// resolver that applies the conflict rule.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/conflict_record.dart';
import '../repositories/conflict_log_repository.dart';
import '../services/conflict_resolver.dart';
import 'case_list_provider.dart' show clockProvider;
import 'household_provider.dart';

/// main() opens the box and supplies it here (tests supply a temporary box).
final conflictLogBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('conflictLogBoxProvider must be overridden'),
);

final conflictLogRepositoryProvider = Provider<ConflictLogRepository>(
  (ref) => ConflictLogRepository(ref.watch(conflictLogBoxProvider)),
);

class ConflictLogNotifier extends StateNotifier<List<ConflictRecord>> {
  final ConflictLogRepository _repository;

  ConflictLogNotifier(ConflictLogRepository repository)
      : _repository = repository,
        super(repository.getAll());

  Future<void> add(ConflictRecord record) async {
    await _repository.save(record);
    state = [record, ...state]; // newest first
  }

  /// Closes the notice. The entry stays in the log.
  Future<void> dismiss(String id) async {
    final index = state.indexWhere((r) => r.id == id);
    if (index == -1 || state[index].dismissed) return;
    final updated = state[index].copyWith(dismissed: true);
    await _repository.save(updated);
    state = [for (final r in state) r.id == id ? updated : r];
  }
}

final conflictLogProvider =
    StateNotifierProvider<ConflictLogNotifier, List<ConflictRecord>>(
  (ref) => ConflictLogNotifier(ref.watch(conflictLogRepositoryProvider)),
);

/// All logged conflicts of one household, newest first.
final conflictsForHouseholdProvider =
    Provider.family<List<ConflictRecord>, String>(
  (ref, householdId) =>
      ref.watch(conflictLogProvider).where((c) => c.householdId == householdId).toList(),
);

/// The newest conflict of the household whose notice was not closed yet, or null.
final conflictNoticeProvider = Provider.family<ConflictRecord?, String>(
  (ref, householdId) {
    for (final conflict in ref.watch(conflictsForHouseholdProvider(householdId))) {
      if (!conflict.dismissed) return conflict;
    }
    return null;
  },
);

final conflictResolverProvider = Provider<ConflictResolver>(
  (ref) => ConflictResolver(
    clock: ref.watch(clockProvider),
    adoptVersion: (household) => ref.read(householdProvider.notifier).update(household),
    saveConflict: (record) => ref.read(conflictLogProvider.notifier).add(record),
  ),
);
