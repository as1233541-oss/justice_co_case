// App entry point. Opens the Hive boxes and hands them to Riverpod.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'providers/household_provider.dart';
import 'providers/sync_status_provider.dart';
import 'providers/visit_provider.dart';
import 'screens/dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final householdBox = await Hive.openBox<String>('households');
  final visitBox = await Hive.openBox<String>('visits');
  final pendingBox = await Hive.openBox<String>('pending_sync');
  final syncedBox = await Hive.openBox<String>('synced_records');

  runApp(
    ProviderScope(
      overrides: [
        householdBoxProvider.overrideWithValue(householdBox),
        visitBoxProvider.overrideWithValue(visitBox),
        pendingBoxProvider.overrideWithValue(pendingBox),
        syncedBoxProvider.overrideWithValue(syncedBox),
      ],
      child: const SupervisorApp(),
    ),
  );
}

class SupervisorApp extends StatelessWidget {
  const SupervisorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Supervisor Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
      ),
      home: const DashboardScreen(),
    );
  }
}
