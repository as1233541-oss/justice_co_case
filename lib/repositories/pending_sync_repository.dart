// Stores the IDs of records waiting to be uploaded in a "pending" Hive box,
// and the IDs that were already uploaded in a "synced" Hive box.
// Only the Riverpod providers call this class; widgets never do.
import 'package:hive/hive.dart';

class PendingSyncRepository {
  final Box<String> pendingBox; // key = record id, value = time it was queued
  final Box<String> syncedBox; // key = record id, value = time it was synced

  const PendingSyncRepository({
    required this.pendingBox,
    required this.syncedBox,
  });

  Future<void> enqueue(String recordId) =>
      pendingBox.put(recordId, DateTime.now().toIso8601String());

  List<String> getPendingIds() => pendingBox.keys.cast<String>().toList();

  int get pendingCount => pendingBox.length;

  int get syncedCount => syncedBox.length;

  /// Emits an event whenever the pending box changes.
  Stream<BoxEvent> watchPending() => pendingBox.watch();

  /// Mock sync: moves every pending ID into the synced box, then clears the
  /// pending box. Returns how many records were moved.
  Future<int> syncAll() async {
    final ids = getPendingIds();
    if (ids.isEmpty) return 0;

    final now = DateTime.now().toIso8601String();
    await syncedBox.putAll({for (final id in ids) id: now});
    await pendingBox.deleteAll(ids);
    return ids.length;
  }
}
