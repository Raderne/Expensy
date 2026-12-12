import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'dashboard_summary.dart';

/// Where this month's spending stands against the budget, for the Home hero.
///
/// This month's recurring bills are set aside first, so paying rent on the 1st
/// doesn't read as overspending. "Pace" is the bills already paid plus the
/// even share of what's left for everything else: on the 5th of a 31-day month
/// with a $2,200 budget and $900 rent paid, 900 + 1,300 × 5 / 31 ≈ $1,110.
///
/// BudgetWidgetProvider.kt repeats these rules for the home-screen widget.
@immutable
class BudgetPace {
  final double budget;
  final double spent;
  final int daysInMonth;

  /// The part of [spent] that was recurring bills, and what they'll still take.
  final double billsPaid;
  final double billsDue;

  /// Day of month, 1-based (today).
  final int day;

  const BudgetPace({
    required this.budget,
    required this.spent,
    required this.daysInMonth,
    required this.day,
    this.billsPaid = 0,
    this.billsDue = 0,
  });

  factory BudgetPace.of(BudgetInfo info, DateTime now) {
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    return BudgetPace(
      budget: info.amount,
      spent: info.spent,
      daysInMonth: daysInMonth,
      day: now.day,
      billsPaid: info.billsPaid,
      billsDue: info.billsDue,
    );
  }

  /// Budget left this month. Negative once over budget.
  double get left => budget - spent;

  bool get isOver => left < 0;

  /// Days after today until the month ends (0 on the last day).
  int get daysAfterToday => daysInMonth - day;

  /// What's left once the bills still to come are held back. Never negative.
  double get free => math.max(0, left - billsDue);

  /// What's [free] per day for the rest of the month. When today is the last
  /// day, all of it is today's allowance.
  double get dailyAllowance => free / math.max(1, daysAfterToday);

  /// Target for total spending by the end of today. When the bills alone are
  /// more than the budget this falls below [billsPaid], so it's never on pace.
  double get paceAmount => math.max(
    0,
    billsPaid + (budget - billsPaid - billsDue) * day / daysInMonth,
  );

  /// Fraction of the budget spent, clamped to 0..1 for drawing.
  double get spentFraction =>
      budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);

  /// Where the pace marker sits on the bar, 0..1.
  double get paceFraction =>
      budget <= 0 ? 0 : (paceAmount / budget).clamp(0.0, 1.0);

  /// At or under the pace line. A cent of rounding slack keeps
  /// "exactly on pace" from reading as behind.
  bool get onPace => spent <= paceAmount + 0.005;
}
