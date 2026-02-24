class DashboardSummary {
  const DashboardSummary({
    required this.totalToday,
    required this.completedToday,
    required this.pendingToday,
    required this.monthlyCompletionPercent,
  });

  final int totalToday;
  final int completedToday;
  final int pendingToday;
  final double monthlyCompletionPercent;
}
