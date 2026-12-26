// Saves the conflict log in a Hive box (one JSON string per entry). Only the
// conflict log provider calls this class.
import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/conflict_record.dart';

class ConflictLogRepository {
  final Box<String> box;

  const ConflictLogRepository(this.box);

  Future<void> save(ConflictRecord record) =>
      box.put(record.id, json.encode(record.toJson()));

  /// Newest first.
  List<ConflictRecord> getAll() {
    final records = <ConflictRecord>[];
    for (final raw in box.values) {
      try {
        records.add(ConflictRecord.fromJson(json.decode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip an entry that cannot be read instead of crashing the app.
      }
    }
    records.sort((a, b) => b.resolvedAt.compareTo(a.resolvedAt));
    return records;
  }
}
