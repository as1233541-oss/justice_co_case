// App entry point. Opens the local orders box and starts the app.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'providers/order_history_provider.dart';
import 'providers/sync_provider.dart';
import 'screens/catalogue_screen.dart';

const String _ordersBoxName = 'orders';

/// Opens the orders box; if the file is corrupted it is recreated so the app can start.
Future<Box<String>> _openOrdersBox() async {
  try {
    return await Hive.openBox<String>(_ordersBoxName);
  } catch (_) {
    await Hive.deleteBoxFromDisk(_ordersBoxName);
    return Hive.openBox<String>(_ordersBoxName);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final ordersBox = await _openOrdersBox();

  runApp(
    ProviderScope(
      overrides: [ordersBoxProvider.overrideWithValue(ordersBox)],
      child: const TaskFlowApp(),
    ),
  );
}

class TaskFlowApp extends ConsumerWidget {
  /// The first screen. Tests pass a catalogue wired to a fake product repository.
  final Widget home;

  const TaskFlowApp({super.key, this.home = const CatalogueScreen()});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Creating the sync provider here keeps background sync running for the
    // whole app: it syncs at start-up and whenever the device is back online.
    ref.read(syncProvider);

    return MaterialApp(
      title: 'TaskFlow Shop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3B5BDB)),
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
      ),
      home: home,
    );
  }
}
