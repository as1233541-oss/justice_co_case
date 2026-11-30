// The three numbers shown on the dashboard. Dummy values for now; later
// they can come from an API or a local database.
class DashboardStats {
  final int totalHouseholds;
  final int visitsToday;
  final int pendingSync;

  const DashboardStats({
    required this.totalHouseholds,
    required this.visitsToday,
    required this.pendingSync,
  });

  static const DashboardStats dummy = DashboardStats(
    totalHouseholds: 1248,
    visitsToday: 37,
    pendingSync: 12,
  );
}
