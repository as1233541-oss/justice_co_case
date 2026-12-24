// Reads and writes households in a Hive box (one JSON string per household).
// Only the Riverpod providers call this class; widgets never do.
import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/household.dart';

class HouseholdRepository {
  final Box<String> box;

  const HouseholdRepository(this.box);

  // Create
  Future<void> add(Household household) =>
      box.put(household.id, json.encode(household.toJson()));

  // Read
  List<Household> getAll() {
    final result = <Household>[];
    for (final raw in box.values) {
      try {
        result.add(Household.fromJson(json.decode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip a record that cannot be read instead of crashing the app.
      }
    }
    return result;
  }

  /// One record by id, or null if it is missing or unreadable.
  Household? getById(String id) {
    final raw = box.get(id);
    if (raw == null) return null;
    try {
      return Household.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // Update
  Future<void> update(Household household) =>
      box.put(household.id, json.encode(household.toJson()));

  // Delete
  Future<void> delete(String id) => box.delete(id);
}
