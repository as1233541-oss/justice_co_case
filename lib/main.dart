import 'package:flutter/material.dart';

import 'dashboard/dashboard_page.dart';
import 'dashboard/dashboard_stats.dart';

void main() => runApp(const SupervisorApp());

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
      home: const DashboardPage(stats: DashboardStats.dummy),
    );
  }
}
