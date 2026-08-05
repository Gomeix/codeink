class DashboardSummary {
  final int totalBookings;
  final int pending;
  final int confirmed;
  final int completed;
  final int canceled;
  final double revenue;
  final double cost;
  final double profit;

  const DashboardSummary({
    this.totalBookings = 0,
    this.pending = 0,
    this.confirmed = 0,
    this.completed = 0,
    this.canceled = 0,
    this.revenue = 0,
    this.cost = 0,
    this.profit = 0,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) => DashboardSummary(
    totalBookings: int.tryParse('${json['totalBookings'] ?? 0}') ?? 0,
    pending: int.tryParse('${json['pending'] ?? 0}') ?? 0,
    confirmed: int.tryParse('${json['confirmed'] ?? 0}') ?? 0,
    completed: int.tryParse('${json['completed'] ?? 0}') ?? 0,
    canceled: int.tryParse('${json['canceled'] ?? 0}') ?? 0,
    revenue: double.tryParse('${json['revenue'] ?? 0}') ?? 0,
    cost: double.tryParse('${json['cost'] ?? 0}') ?? 0,
    profit: double.tryParse('${json['profit'] ?? 0}') ?? 0,
  );
}
