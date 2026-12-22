import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/providers/sync_status_provider.dart';

void main() {
  late Directory tempDir;
  late Box<String> pendingBox;
  late Box<String> syncedBox;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_sync_test');
    Hive.init(tempDir.path);
    pendingBox = await Hive.openBox<String>('pending_sync');
    syncedBox = await Hive.openBox<String>('synced_records');
  });

  tearDown(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(overrides: [
      pendingBoxProvider.overrideWithValue(pendingBox),
      syncedBoxProvider.overrideWithValue(syncedBox),
      syncDelayProvider.overrideWithValue(Duration.zero),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  test('adding a fake record updates the pending count', () async {
    final container = makeContainer();
    final notifier = container.read(syncStatusProvider.notifier);
    expect(container.read(syncStatusProvider).pendingCount, 0);

    await notifier.enqueue('fake-1');
    expect(container.read(syncStatusProvider).pendingCount, 1);

    await notifier.enqueue('fake-2');
    expect(container.read(syncStatusProvider).pendingCount, 2);
  });

  test('a record written straight into the Hive box is picked up', () async {
    final container = makeContainer();
    expect(container.read(syncStatusProvider).pendingCount, 0);

    await pendingBox.put('fake-3', 'queued');
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(container.read(syncStatusProvider).pendingCount, 1);
  });

  test('Retry Sync moves pending records to synced and clears the queue',
      () async {
    final container = makeContainer();
    final notifier = container.read(syncStatusProvider.notifier);
    for (final id in ['a', 'b', 'c']) {
      await notifier.enqueue(id);
    }

    final moved = await notifier.retrySync();

    final status = container.read(syncStatusProvider);
    expect(moved, 3);
    expect(status.pendingCount, 0);
    expect(status.syncedCount, 3);
    expect(status.isSyncing, isFalse);
    expect(pendingBox.isEmpty, isTrue);
    expect(syncedBox.length, 3);
  });

  test('Retry Sync with an empty queue moves nothing', () async {
    final container = makeContainer();
    final moved = await container.read(syncStatusProvider.notifier).retrySync();

    expect(moved, 0);
    expect(container.read(syncStatusProvider).syncedCount, 0);
  });
}
