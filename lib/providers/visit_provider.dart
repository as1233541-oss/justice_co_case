// Riverpod providers for visits. The notifier keeps the list in memory
// and mirrors every change into Hive through VisitRepository.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/visit.dart';
import '../repositories/visit_repository.dart';

/// The Hive box for visits. main() opens it and supplies it through a
/// ProviderScope override (tests override it with a temporary box).
final visitBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('visitBoxProvider must be overridden'),
);

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => VisitRepository(ref.watch(visitBoxProvider)),
);

class VisitNotifier extends StateNotifier<List<Visit>> {
  final VisitRepository _repository;

  VisitNotifier(VisitRepository repository)
      : _repository = repository,
        super(repository.getAll());

  Future<void> add(Visit visit) async {
    await _repository.add(visit);
    state = [...state, visit];
  }

  Future<void> remove(String id) async {
    await _repository.delete(id);
    state = state.where((v) => v.id != id).toList();
  }

  /// Saves many visits at once (ids that already exist are skipped).
  Future<void> addAll(List<Visit> visits) async {
    final existing = state.map((v) => v.id).toSet();
    final added = <Visit>[];
    for (final visit in visits) {
      if (existing.contains(visit.id)) continue;
      await _repository.add(visit);
      added.add(visit);
    }
    state = [...state, ...added];
  }

  /// Marks one visit as synced (called when the server accepted it).
  Future<void> markSynced(String id) async {
    final index = state.indexWhere((v) => v.id == id);
    if (index == -1 || state[index].synced) return;
    final updated = state[index].copyWith(synced: true);
    await _repository.update(updated);
    state = [for (final v in state) v.id == id ? updated : v];
  }

  /// Marks every pending visit as synced (used after a successful upload).
  Future<void> markAllSynced() async {
    final updated = <Visit>[];
    for (final visit in state) {
      if (visit.synced) {
        updated.add(visit);
      } else {
        final synced = visit.copyWith(synced: true);
        await _repository.update(synced);
        updated.add(synced);
      }
    }
    state = updated;
  }
}

final visitProvider = StateNotifierProvider<VisitNotifier, List<Visit>>(
  (ref) => VisitNotifier(ref.watch(visitRepositoryProvider)),
);
