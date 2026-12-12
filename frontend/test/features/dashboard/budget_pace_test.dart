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

  group('with recurring bills', () {
    BudgetPace on(int day, double spent, double paid, double due) =>
        BudgetPace.of(
          BudgetInfo(
            amount: 2200,
            spent: spent,
            pct: 0,
            billsPaid: paid,
            billsDue: due,
          ),
          DateTime(2026, 12, day),
        );

    test('rent paid on the 1st is on pace', () {
      final p = on(1, 900, 900, 0);
      expect(p.paceAmount, closeTo(900 + 1300 / 31, 1e-9));
      expect(p.onPace, isTrue);
      expect(p.spentFraction, lessThan(p.paceFraction));
    });

    test('everyday spending above its own share is over pace', () {
      // 1,300 for everyday spending: 503 by the 12th.
      expect(on(12, 900 + 500, 900, 0).onPace, isTrue);
      expect(on(12, 900 + 510, 900, 0).onPace, isFalse);
    });

    test('paying a bill that was held back changes neither figure', () {
      final before = on(12, 400, 0, 900);
      final after = on(12, 1300, 900, 0);
      expect(before.onPace, after.onPace);
      expect(before.dailyAllowance, closeTo(900 / 19, 1e-9));
      expect(after.dailyAllowance, closeTo(before.dailyAllowance, 1e-9));
    });

    test('bills larger than the budget leave nothing a day', () {
      final p = on(5, 1000, 1000, 1500);
      expect(p.isOver, isFalse);
      expect(p.onPace, isFalse);
      expect(p.dailyAllowance, 0);
    });

    test('summaries without bill figures still read', () {
      final info = BudgetInfo.fromJson(const {'amount': 100, 'spent': 5, 'pct': 5});
      expect(info.billsPaid, 0);
      expect(info.billsDue, 0);
    });
  });
}
