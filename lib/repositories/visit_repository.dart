// Reads and writes visits in a Hive box (one JSON string per visit).
// Only the Riverpod providers call this class; widgets never do.
import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/visit.dart';

class VisitRepository {
  final Box<String> box;

  const VisitRepository(this.box);

  // Create
  Future<void> add(Visit visit) => box.put(visit.id, json.encode(visit.toJson()));

  // Read
  List<Visit> getAll() {
    final result = <Visit>[];
    for (final raw in box.values) {
      try {
        result.add(Visit.fromJson(json.decode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip a record that cannot be read instead of crashing the app.
      }
    }
    return result;
  }

  // Update
  Future<void> update(Visit visit) =>
      box.put(visit.id, json.encode(visit.toJson()));

  // Delete
  Future<void> delete(String id) => box.delete(id);
}
