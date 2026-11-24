// P7 (exhibition cut): profit/loss + what-if + TNAU harvest schedule.
// Pure functions, no prices built in: the owner types the local rate.

/// TNAU Agritech (docs/SOURCES.md): first harvest at 90 days after planting,
/// then every 75 days.
const firstHarvestDays = 90;
const harvestEveryDays = 75;

class ProfitResult {
  const ProfitResult(this.revenue, this.cost, this.profit);
  final double revenue;
  final double cost;
  final double profit;
  bool get isLoss => profit < 0;

  /// Profit as a share of cost (null when there is no cost).
  double? get marginPct => cost <= 0 ? null : profit / cost * 100;
}

/// [pricePerKg] in rupees, [yieldKg] in kg, [cost] total rupees.
/// [priceChangePct] is the what-if slider, e.g. -20 = price 20 % lower.
ProfitResult? profit({
  required double? pricePerKg,
  required double? yieldKg,
  required double? cost,
  double priceChangePct = 0,
}) {
  if (pricePerKg == null || yieldKg == null || pricePerKg < 0 || yieldKg < 0) return null;
  final c = (cost == null || cost < 0) ? 0.0 : cost;
  final rev = pricePerKg * (1 + priceChangePct / 100) * yieldKg;
  return ProfitResult(rev, c, rev - c);
}

/// Price per kg at which revenue equals cost (null if yield is 0).
double? breakEvenPrice({required double? yieldKg, required double? cost}) {
  if (yieldKg == null || yieldKg <= 0 || cost == null || cost < 0) return null;
  return cost / yieldKg;
}

class HarvestPlan {
  const HarvestPlan(this.ageDays, this.nextHarvest, this.daysLeft, this.harvestNumber);
  final int ageDays; // days since planting
  final DateTime nextHarvest;
  final int daysLeft; // 0 = today
  final int harvestNumber; // 1 = first harvest
}

/// Next harvest date from the planting date (dates only, no time of day).
HarvestPlan? harvestPlan(DateTime? planted, DateTime today) {
  if (planted == null) return null;
  final p = DateTime(planted.year, planted.month, planted.day);
  final t = DateTime(today.year, today.month, today.day);
  final age = t.difference(p).inDays;
  if (age < 0) return null; // planting date in the future
  int n;
  int dueAt;
  if (age <= firstHarvestDays) {
    n = 1;
    dueAt = firstHarvestDays;
  } else {
    n = 2 + (age - firstHarvestDays - 1) ~/ harvestEveryDays;
    dueAt = firstHarvestDays + (n - 1) * harvestEveryDays;
  }
  final next = p.add(Duration(days: dueAt));
  return HarvestPlan(age, next, next.difference(t).inDays, n);
}
