import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../../features/dashboard/application/dashboard_controller.dart';
import '../../features/dashboard/domain/recent_transaction.dart';
import '../../features/goals/domain/goal.dart';
import '../../features/settings/domain/widget_appearance.dart';
import '../widgets/category_avatar.dart';

/// Pushes the latest app data to the Android home-screen widgets.
///
/// Data is written to the `home_widget` shared-preferences bucket as plain
/// strings/bools (numbers go out as strings so the Kotlin side never has to
/// guess int-vs-long over the platform channel), then the matching AppWidget
/// providers are asked to redraw. Whatever was last written survives in
/// SharedPreferences, so the widgets keep rendering when the app isn't running.
///
/// Dates and budget figures go out raw: the widgets work out "Yesterday",
/// days left and pace themselves, so those stay right without the app.
class HomeWidgetService {
  HomeWidgetService._();

  /// Most transaction rows a tall Latest widget can show.
  static const maxRows = 4;

  /// Send the budget and latest transactions, and redraw those widgets.
  static Future<void> sync(DashboardState state) async {
    await _write(dashboardWidgetData(state));
    await _redraw(const [
      WidgetType.budget,
      WidgetType.recent,
      WidgetType.quickAdd,
    ]);
  }

  /// Send the goal to show, and redraw the goal widget.
  static Future<void> syncGoals(List<Goal> goals) async {
    await _write(goalWidgetData(goals));
    await _redraw(const [WidgetType.goal]);
  }

  /// Wipe widget data to its signed-out state (call on logout).
  static Future<void> clear() async {
    await _write({
      'signed_in': false,
      'budget_is_set': false,
      'budget_amount': '',
      'budget_spent': '',
      'budget_bills_paid': '',
      'budget_bills_due': '',
      'budget_month': '',
      'tx_count': '0',
      for (var i = 0; i < maxRows; i++) ..._emptyRow(i),
      ...goalWidgetData(const []),
    });
    await _redraw(WidgetType.values);
  }

  static Future<void> _write(Map<String, Object> data) async {
    for (final e in data.entries) {
      switch (e.value) {
        case final bool v:
          await HomeWidget.saveWidgetData<bool>(e.key, v);
        default:
          await HomeWidget.saveWidgetData<String>(e.key, e.value.toString());
      }
    }
  }

  static Future<void> _redraw(List<WidgetType> types) => Future.wait([
    for (final t in types) HomeWidget.updateWidget(androidName: t.providerName),
  ]);
}

/// The keys the Budget and Latest widgets read.
@visibleForTesting
Map<String, Object> dashboardWidgetData(DashboardState state) {
  final budget = state.summary.budget;
  final rows = state.recentTransactions
      .take(HomeWidgetService.maxRows)
      .toList();
  return {
    'signed_in': true,
    'budget_is_set': budget.isSet,
    'budget_amount': budget.amount.toStringAsFixed(2),
    'budget_spent': budget.spent.toStringAsFixed(2),
    'budget_bills_paid': budget.billsPaid.toStringAsFixed(2),
    'budget_bills_due': budget.billsDue.toStringAsFixed(2),
    'budget_month': state.month,
    'tx_count': '${rows.length}',
    for (var i = 0; i < HomeWidgetService.maxRows; i++)
      // Empty rows are cleared so a deleted transaction doesn't linger.
      ...(i < rows.length ? _row(i, rows[i]) : _emptyRow(i)),
  };
}

/// The keys the Goal widget reads: the goal furthest from done, as on Home.
@visibleForTesting
Map<String, Object> goalWidgetData(List<Goal> goals) {
  final goal = widgetGoal(goals);
  if (goal == null) {
    return const {
      'goal_name': '',
      'goal_pct': '0',
      'goal_left': '',
      'goal_color': '',
      'goal_icon': '',
    };
  }
  return {
    'goal_name': goal.name,
    'goal_pct': '${goal.pct}',
    'goal_left': goalLeftLabel(goal),
    'goal_color': _hex(goal.colorValue),
    'goal_icon': '${goal.iconData.codePoint}',
  };
}

/// Which goal the widget shows, or null when there are none.
Goal? widgetGoal(List<Goal> goals) => goals.isEmpty
    ? null
    : goals.reduce((a, b) => b.progress < a.progress ? b : a);

String goalLeftLabel(Goal goal) => goal.isComplete
    ? 'Goal reached'
    : '${NumberFormat.simpleCurrency(locale: 'en_US', decimalDigits: 0).format(goal.remaining)} to go';

Map<String, Object> _row(int i, RecentTransaction t) {
  final income = t.amount >= 0;
  final money = NumberFormat.simpleCurrency(locale: 'en_US');
  return {
    'tx${i}_label': t.category.label,
    'tx${i}_note': t.note ?? '',
    'tx${i}_amount': '${income ? '+' : '−'}${money.format(t.amount.abs())}',
    'tx${i}_income': income,
    'tx${i}_abbr': t.category.abbr,
    'tx${i}_color': _hex(t.category.colorValue),
    'tx${i}_icon': '${kCategoryIcons[t.category.key]?.codePoint ?? ''}',
    'tx${i}_date': DateFormat('yyyy-MM-dd', 'en_US').format(t.occurredAt),
  };
}

Map<String, Object> _emptyRow(int i) => {
  for (final k in const ['label', 'note', 'amount', 'abbr', 'icon', 'date'])
    'tx${i}_$k': '',
};

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
