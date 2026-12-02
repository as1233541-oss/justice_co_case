// Riverpod providers for households. The notifier keeps the list in memory
// and mirrors every change into Hive through HouseholdRepository.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/household.dart';
import '../repositories/household_repository.dart';

/// The Hive box for households. main() opens it and supplies it through a
/// ProviderScope override (tests override it with a temporary box).
final householdBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('householdBoxProvider must be overridden'),
);

final householdRepositoryProvider = Provider<HouseholdRepository>(
  (ref) => HouseholdRepository(ref.watch(householdBoxProvider)),
);

class HouseholdNotifier extends StateNotifier<List<Household>> {
  final HouseholdRepository _repository;

  HouseholdNotifier(HouseholdRepository repository)
      : _repository = repository,
        super(repository.getAll());

  Future<void> add(Household household) async {
    await _repository.add(household);
    state = [...state, household];
  }

  Future<void> update(Household household) async {
    await _repository.update(household);
    state = [for (final h in state) h.id == household.id ? household : h];
  }

  Future<void> remove(String id) async {
    await _repository.delete(id);
    state = state.where((h) => h.id != id).toList();
  }
}

final householdProvider =
    StateNotifierProvider<HouseholdNotifier, List<Household>>(
  (ref) => HouseholdNotifier(ref.watch(householdRepositoryProvider)),
);
