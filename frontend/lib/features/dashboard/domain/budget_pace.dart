import 'package:flutter/foundation.dart';

import 'dashboard_summary.dart';

/// Where this month's spending stands against the budget, for the Home hero.
///
/// "Pace" is the straight-line share of the budget you'd have spent by the
/// end of today if you spread it evenly over the month: on the 5th of a
/// 31-day month with a $2,200 budget that's 2,200 × 5 / 31 ≈ $355.
@immutable
class BudgetPace {
  final double budget;
  final double spent;
  final int daysInMonth;

  /// Day of month, 1-based (today).
  final int day;

  const BudgetPace({
    required this.budget,
    required this.spent,
    required this.daysInMonth,
    required this.day,
  });

  factory BudgetPace.of(BudgetInfo info, DateTime now) {
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    return BudgetPace(
      budget: info.amount,
      spent: info.spent,
      daysInMonth: daysInMonth,
      day: now.day,
    );
  }

  /// Budget left this month. Negative once over budget.
  double get left => budget - spent;

  bool get isOver => left < 0;

  /// Days after today until the month ends (0 on the last day).
  int get daysAfterToday => daysInMonth - day;

  /// What remains per day for the rest of the month. When today is the last
  /// day, all of what's left is today's allowance. Never negative.
  double get dailyAllowance {
    if (isOver) return 0;
    final days = daysAfterToday == 0 ? 1 : daysAfterToday;
    return left / days;
  }

  /// Even-spend target by the end of today.
  double get paceAmount => budget * day / daysInMonth;

  /// Fraction of the budget spent, clamped to 0..1 for drawing.
  double get spentFraction =>
      budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);

  /// Where the pace marker sits on the bar, 0..1.
  double get paceFraction => (day / daysInMonth).clamp(0.0, 1.0);

  /// At or under the even-spend line. A cent of rounding slack keeps
  /// "exactly on pace" from reading as behind.
  bool get onPace => spent <= paceAmount + 0.005;
}
