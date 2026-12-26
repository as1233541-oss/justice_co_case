// App entry point. Opens the Hive boxes and hands them to Riverpod.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'providers/conflict_log_provider.dart';
import 'providers/household_provider.dart';
import 'providers/sync_queue_provider.dart';
import 'providers/visit_provider.dart';
import 'screens/dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final householdBox = await Hive.openBox<String>('households');
  final visitBox = await Hive.openBox<String>('visits');
  final syncQueueBox = await Hive.openBox<String>('sync_queue');
  final conflictLogBox = await Hive.openBox<String>('conflict_log');

  runApp(
    ProviderScope(
      overrides: [
        householdBoxProvider.overrideWithValue(householdBox),
        visitBoxProvider.overrideWithValue(visitBox),
        syncQueueBoxProvider.overrideWithValue(syncQueueBox),
        conflictLogBoxProvider.overrideWithValue(conflictLogBox),
      ],
      child: const SupervisorApp(),
    ),
  );
}

class SupervisorApp extends ConsumerWidget {
  const SupervisorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Creating the queue here keeps it running for the whole app: it queues every
    // saved record and retries failed syncs in the background.
    ref.read(syncQueueProvider);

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
