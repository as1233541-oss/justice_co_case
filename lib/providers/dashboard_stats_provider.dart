// Derives the three dashboard numbers from the household and visit lists.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/dashboard_stats.dart';
import 'household_provider.dart';
import 'visit_provider.dart';

final dashboardStatsProvider = Provider<DashboardStats>((ref) {
  final households = ref.watch(householdProvider);
  final visits = ref.watch(visitProvider);
  final now = DateTime.now();

  bool isToday(DateTime d) =>
      d.year == now.year && d.month == now.month && d.day == now.day;

  return DashboardStats(
    totalHouseholds: households.length,
    visitsToday: visits.where((v) => isToday(v.visitedAt)).length,
    pendingSync: visits.where((v) => !v.synced).length,
  );
});
