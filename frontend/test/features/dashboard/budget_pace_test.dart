import 'package:expensy/features/dashboard/domain/budget_pace.dart';
import 'package:expensy/features/dashboard/domain/dashboard_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const budget = BudgetInfo(amount: 2200, spent: 350.59, pct: 16);

  test('left, allowance and pace on Dec 5 of a 31-day month', () {
    final p = BudgetPace.of(budget, DateTime(2026, 12, 5, 15));
    expect(p.daysInMonth, 31);
    expect(p.daysAfterToday, 26);
    expect(p.left, closeTo(1849.41, 1e-9));
    expect(p.dailyAllowance, closeTo(1849.41 / 26, 1e-9));
    expect(p.paceAmount, closeTo(2200 * 5 / 31, 1e-9));
    expect(p.onPace, isTrue);
    expect(p.isOver, isFalse);
  });

  test('behind pace when spending outruns the even line', () {
    final p = BudgetPace.of(
      const BudgetInfo(amount: 3000, spent: 1200, pct: 40),
      DateTime(2026, 2, 10), // pace = 3000 × 10 / 28 ≈ 1071
    );
    expect(p.daysInMonth, 28);
    expect(p.onPace, isFalse);
  });

  test('last day of the month gives all that is left as today', () {
    final p = BudgetPace.of(
      const BudgetInfo(amount: 1000, spent: 900, pct: 90),
      DateTime(2026, 4, 30),
    );
    expect(p.daysAfterToday, 0);
    expect(p.dailyAllowance, closeTo(100, 1e-9));
  });

  test('over budget: negative left, zero allowance, bar clamped', () {
    final p = BudgetPace.of(
      const BudgetInfo(amount: 500, spent: 640, pct: 128),
      DateTime(2026, 12, 20),
    );
    expect(p.isOver, isTrue);
    expect(p.left, closeTo(-140, 1e-9));
    expect(p.dailyAllowance, 0);
    expect(p.spentFraction, 1.0);
  });
}
