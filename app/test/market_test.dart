import 'package:flutter_test/flutter_test.dart';
import 'package:smart_agro/src/market/market_calc.dart';

void main() {
  group('profit / loss', () {
    test('profit, loss and margin', () {
      final p = profit(pricePerKg: 100, yieldKg: 5, cost: 300)!;
      expect([p.revenue, p.cost, p.profit, p.isLoss], [500.0, 300.0, 200.0, false]);
      expect(p.marginPct, closeTo(66.67, 0.01));
      final l = profit(pricePerKg: 40, yieldKg: 5, cost: 300)!;
      expect(l.profit, -100.0);
      expect(l.isLoss, isTrue);
    });
    test('what-if slider changes the price', () {
      expect(profit(pricePerKg: 100, yieldKg: 5, cost: 300, priceChangePct: -20)!.profit, 100.0);
      expect(profit(pricePerKg: 100, yieldKg: 5, cost: 300, priceChangePct: 50)!.revenue, 750.0);
    });
    test('missing or negative inputs: no made-up result', () {
      expect(profit(pricePerKg: null, yieldKg: 5, cost: 1), isNull);
      expect(profit(pricePerKg: 10, yieldKg: -1, cost: 1), isNull);
      expect(profit(pricePerKg: 10, yieldKg: 2, cost: null)!.profit, 20.0); // no cost = 0
      expect(profit(pricePerKg: 10, yieldKg: 2, cost: 0)!.marginPct, isNull);
    });
    test('break-even price', () {
      expect(breakEvenPrice(yieldKg: 4, cost: 300), 75.0);
      expect(breakEvenPrice(yieldKg: 0, cost: 300), isNull);
    });
  });

  group('harvest plan (TNAU 90 days, then every 75)', () {
    final planted = DateTime(2026, 8, 1);
    test('before the first harvest', () {
      final h = harvestPlan(planted, DateTime(2026, 9, 10))!;
      expect(h.harvestNumber, 1);
      expect(h.nextHarvest, DateTime(2026, 10, 30)); // day 90
      expect(h.daysLeft, 50);
    });
    test('exactly on day 90 = today', () {
      final h = harvestPlan(planted, DateTime(2026, 10, 30))!;
      expect([h.harvestNumber, h.daysLeft], [1, 0]);
    });
    test('after the first: second at day 165, third at 240', () {
      expect(
        harvestPlan(planted, DateTime(2026, 10, 31))!.nextHarvest,
        planted.add(const Duration(days: 165)),
      );
      expect(harvestPlan(planted, planted.add(const Duration(days: 166)))!.harvestNumber, 3);
    });
    test('no date or future date -> null', () {
      expect(harvestPlan(null, DateTime(2026)), isNull);
      expect(harvestPlan(DateTime(2027), DateTime(2026)), isNull);
    });
  });
}
