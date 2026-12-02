// The three numbers shown on the dashboard. They are computed from the
// Riverpod providers (see providers/dashboard_stats_provider.dart).
class DashboardStats {
  final int totalHouseholds;
  final int visitsToday;
  final int pendingSync;

  const DashboardStats({
    required this.totalHouseholds,
    required this.visitsToday,
    required this.pendingSync,
  });
}
