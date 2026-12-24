// Saves the sync queue in a Hive box (one JSON string per item, key = item id),
// so queued records survive an app restart. Only the sync provider calls it.
import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/sync_queue_item.dart';

class SyncQueueRepository {
  final Box<String> box;

  const SyncQueueRepository(this.box);

  Future<void> save(SyncQueueItem item) =>
      box.put(item.id, json.encode(item.toJson()));

  Future<void> delete(String id) => box.delete(id);

  List<SyncQueueItem> getAll() {
    final items = <SyncQueueItem>[];
    for (final raw in box.values) {
      try {
        items.add(SyncQueueItem.fromJson(json.decode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip an item that cannot be read instead of crashing the app.
      }
    }
    items.sort((a, b) => a.seq.compareTo(b.seq));
    return items;
  }
}
