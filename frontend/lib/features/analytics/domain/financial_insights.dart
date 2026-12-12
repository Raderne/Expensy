import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../core/money.dart';

enum InsightAiStatus { generated, unavailable }

/// How the month went, decided by the server from the figures.
enum InsightVerdictTone { strong, steady, watch, over }

enum InsightOpportunityKind { bill, habit, category, group }

enum InsightActionTarget {
  transactions,
  recurringExpenses,
  incomeSources,
  goals,
  budget,
}

InsightActionTarget _targetFrom(String? raw) {
  switch (raw) {
    case 'recurring_expenses':
      return InsightActionTarget.recurringExpenses;
    case 'income_sources':
      return InsightActionTarget.incomeSources;
    case 'goals':
      return InsightActionTarget.goals;
    case 'budget':
      return InsightActionTarget.budget;
    default:
      return InsightActionTarget.transactions;
  }
}

double _num(Object? value) => (value as num?)?.toDouble() ?? 0;

double? _optNum(Object? value) => (value as num?)?.toDouble();

List<Map<String, dynamic>> _maps(Object? value) =>
    (value as List<dynamic>?)
        ?.whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false) ??
    const [];

Map<String, dynamic>? _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

@immutable
class InsightVerdict {
  final InsightVerdictTone tone;
  final String label;
  final String headline;
  final String detail;

  const InsightVerdict({
    required this.tone,
    required this.label,
    required this.headline,
    required this.detail,
  });

  factory InsightVerdict.fromJson(Map<String, dynamic>? json) {
    final data = json ?? const {};
    return InsightVerdict(
      tone: InsightVerdictTone.values.firstWhere(
        (t) => t.name == data['tone'],
        orElse: () => InsightVerdictTone.steady,
      ),
      label: data['label'] as String? ?? '',
      headline: data['headline'] as String? ?? '',
      detail: data['detail'] as String? ?? '',
    );
  }
}

@immutable
class InsightChip {
  final String label;
  final double? amount;

  const InsightChip({required this.label, required this.amount});

  factory InsightChip.fromJson(Map<String, dynamic> json) => InsightChip(
    label: json['label'] as String? ?? '',
    amount: _optNum(json['amount']),
  );
}

/// A place to save, with the monthly amount worked out by the server.
@immutable
class InsightOpportunity {
  final String id;
  final InsightOpportunityKind kind;
  final InsightActionTarget target;
  final String? categoryId;
  final List<String> transactionIds;
  final double monthlySaving;
  final String title;
  final String detail;
  final List<InsightChip> chips;

  const InsightOpportunity({
    required this.id,
    required this.kind,
    required this.target,
    required this.categoryId,
    required this.transactionIds,
    required this.monthlySaving,
    required this.title,
    required this.detail,
    required this.chips,
  });

  factory InsightOpportunity.fromJson(Map<String, dynamic> json) =>
      InsightOpportunity(
        id: json['id'] as String? ?? '',
        kind: InsightOpportunityKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => InsightOpportunityKind.category,
        ),
        target: _targetFrom(json['target'] as String?),
        categoryId: json['categoryId'] as String?,
        transactionIds:
            (json['transactionIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList(growable: false) ??
            const [],
        monthlySaving: _num(json['monthlySaving']),
        title: json['title'] as String? ?? '',
        detail: json['detail'] as String? ?? '',
        chips: _maps(json['chips']).map(InsightChip.fromJson).toList(),
      );

  /// Bills are a ceiling (cancel it all); the rest are estimates.
  bool get isCeiling => kind == InsightOpportunityKind.bill;

  String get actionLabel {
    switch (kind) {
      case InsightOpportunityKind.bill:
        return 'Open recurring expenses';
      case InsightOpportunityKind.habit:
      case InsightOpportunityKind.group:
        final n = transactionIds.length;
        return n > 1 ? 'See these $n expenses' : 'See expenses';
      case InsightOpportunityKind.category:
        return 'Review these expenses';
    }
  }
}

@immutable
class InsightComingUp {
  final String label;
  final double amount;
  final DateTime? dueAt;
  final bool isIncome;

  const InsightComingUp({
    required this.label,
    required this.amount,
    required this.dueAt,
    required this.isIncome,
  });

  factory InsightComingUp.fromJson(Map<String, dynamic> json) =>
      InsightComingUp(
        label: json['label'] as String? ?? '',
        amount: _num(json['amount']),
        dueAt: DateTime.tryParse(json['dueAt'] as String? ?? ''),
        isIncome: json['kind'] == 'income',
      );
}

/// Money the month left over, pointed at one goal.
@immutable
class InsightNextMove {
  final String? goalId;
  final String goalName;
  final double amount;
  final double remaining;
  final String title;
  final String detail;

  const InsightNextMove({
    required this.goalId,
    required this.goalName,
    required this.amount,
    required this.remaining,
    required this.title,
    required this.detail,
  });

  static InsightNextMove? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    return InsightNextMove(
      goalId: json['goalId'] as String?,
      goalName: json['goalName'] as String? ?? '',
      amount: _num(json['amount']),
      remaining: _num(json['remaining']),
      title: json['title'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
    );
  }
}

@immutable
class InsightScorecard {
  final double income;
  final double expenses;
  final double net;
  final double? savingsRatePct;
  final double? budgetAmount;
  final double? budgetPct;
  final double? incomeChangePct;
  final double? expenseChangePct;

  const InsightScorecard({
    required this.income,
    required this.expenses,
    required this.net,
    required this.savingsRatePct,
    required this.budgetAmount,
    required this.budgetPct,
    required this.incomeChangePct,
    required this.expenseChangePct,
  });

  factory InsightScorecard.fromJson(Map<String, dynamic>? json) {
    final data = json ?? const {};
    return InsightScorecard(
      income: _num(data['income']),
      expenses: _num(data['expenses']),
      net: _num(data['net']),
      savingsRatePct: _optNum(data['savingsRatePct']),
      budgetAmount: _optNum(data['budgetAmount']),
      budgetPct: _optNum(data['budgetPct']),
      incomeChangePct: _optNum(data['incomeChangePct']),
      expenseChangePct: _optNum(data['expenseChangePct']),
    );
  }
}

@immutable
class InsightTrendPoint {
  final String month;
  final double income;
  final double expenses;
  final double net;
  final double? savingsRatePct;
  final bool hasActivity;

  const InsightTrendPoint({
    required this.month,
    required this.income,
    required this.expenses,
    required this.net,
    required this.savingsRatePct,
    required this.hasActivity,
  });

  factory InsightTrendPoint.fromJson(Map<String, dynamic> json) =>
      InsightTrendPoint(
        month: json['month'] as String? ?? '',
        income: _num(json['income']),
        expenses: _num(json['expenses']),
        net: _num(json['net']),
        savingsRatePct: _optNum(json['savingsRatePct']),
        hasActivity: json['hasActivity'] as bool? ?? false,
      );
}

@immutable
class InsightCategoryChange {
  final String categoryId;
  final String label;
  final double amount;
  final double sharePct;
  final double? baselineAmount;
  final double? changePct;

  const InsightCategoryChange({
    required this.categoryId,
    required this.label,
    required this.amount,
    required this.sharePct,
    required this.baselineAmount,
    required this.changePct,
  });

  factory InsightCategoryChange.fromJson(Map<String, dynamic> json) =>
      InsightCategoryChange(
        categoryId: json['categoryId'] as String? ?? '',
        label: json['label'] as String? ?? '',
        amount: _num(json['amount']),
        sharePct: _num(json['sharePct']),
        baselineAmount: _optNum(json['baselineAmount']),
        changePct: _optNum(json['changePct']),
      );
}

@immutable
class InsightCoverage {
  final int historyMonths;
  final int notesAnalysed;
  final List<String> limitations;

  const InsightCoverage({
    required this.historyMonths,
    required this.notesAnalysed,
    required this.limitations,
  });

  factory InsightCoverage.fromJson(Map<String, dynamic>? json) {
    final data = json ?? const {};
    return InsightCoverage(
      historyMonths: (data['historyMonths'] as num?)?.toInt() ?? 0,
      notesAnalysed: (data['notesAnalysed'] as num?)?.toInt() ?? 0,
      limitations:
          (data['limitations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
    );
  }
}

@immutable
class FinancialInsightsReport {
  final int version;
  final String currencyCode;
  final String month;
  final DateTime generatedAt;
  final InsightAiStatus aiStatus;
  final InsightVerdict verdict;
  final List<InsightOpportunity> opportunities;
  final List<InsightComingUp> comingUp;
  final InsightNextMove? nextMove;
  final String? goingWell;
  final InsightScorecard scorecard;
  final List<InsightTrendPoint> trend;
  final List<InsightCategoryChange> categoryChanges;
  final InsightCoverage dataCoverage;

  const FinancialInsightsReport({
    required this.version,
    required this.currencyCode,
    required this.month,
    required this.generatedAt,
    required this.aiStatus,
    required this.verdict,
    required this.opportunities,
    required this.comingUp,
    required this.nextMove,
    required this.goingWell,
    required this.scorecard,
    required this.trend,
    required this.categoryChanges,
    required this.dataCoverage,
  });

  bool get commentaryAvailable => aiStatus == InsightAiStatus.generated;

  /// Kept for the Stats card preview.
  String get headline => verdict.headline;

  factory FinancialInsightsReport.fromJson(Map<String, dynamic> json) =>
      FinancialInsightsReport(
        version: (json['version'] as num?)?.toInt() ?? 0,
        currencyCode: json['currencyCode'] as String? ?? 'USD',
        month: json['month'] as String? ?? '',
        generatedAt:
            DateTime.tryParse(json['generatedAt'] as String? ?? '') ??
            DateTime.now(),
        aiStatus: json['aiStatus'] == 'generated'
            ? InsightAiStatus.generated
            : InsightAiStatus.unavailable,
        verdict: InsightVerdict.fromJson(_map(json['verdict'])),
        opportunities: _maps(
          json['opportunities'],
        ).map(InsightOpportunity.fromJson).toList(),
        comingUp: _maps(
          json['comingUp'],
        ).map(InsightComingUp.fromJson).toList(),
        nextMove: InsightNextMove.fromJson(_map(json['nextMove'])),
        goingWell: _map(json['goingWell'])?['text'] as String?,
        scorecard: InsightScorecard.fromJson(_map(json['scorecard'])),
        trend: _maps(json['trend']).map(InsightTrendPoint.fromJson).toList(),
        categoryChanges: _maps(
          json['categoryChanges'],
        ).map(InsightCategoryChange.fromJson).toList(),
        dataCoverage: InsightCoverage.fromJson(_map(json['dataCoverage'])),
      );
}

String insightPath(InsightActionTarget target) {
  switch (target) {
    case InsightActionTarget.transactions:
      return '/transactions';
    case InsightActionTarget.recurringExpenses:
      return '/profile/recurring-expenses';
    case InsightActionTarget.incomeSources:
      return '/profile/income-sources';
    case InsightActionTarget.goals:
      return '/profile/goals';
    case InsightActionTarget.budget:
      return '/profile';
  }
}

/// "Written today", "Written yesterday", "Written Dec 3".
String insightsWrittenLabel(DateTime generatedAt, DateTime now) {
  final day = DateTime(generatedAt.year, generatedAt.month, generatedAt.day);
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return 'Written today';
  if (days == 1) return 'Written yesterday';
  return 'Written ${DateFormat('MMM d').format(generatedAt)}';
}

String insightsFreshnessLabel(DateTime generatedAt, DateTime now) {
  final diff = now.difference(generatedAt);
  if (diff.isNegative || diff.inMinutes < 1) return 'Generated just now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return 'Generated $m min ago';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return 'Generated $h hr ago';
  }
  return 'Generated ${DateFormat('MMM d').format(generatedAt)}';
}

/// Whole amounts from 100 up, cents below: "8,515 DH", "15.99 DH".
String formatInsightMoney(double amount, String currencyCode) {
  final abs = amount.abs();
  final whole = abs >= 100 || abs == abs.roundToDouble();
  final digits = whole ? 0 : 2;
  final format = currencyCode == kBaseCurrency
      ? moneyFormat(decimalDigits: digits)
      : NumberFormat.simpleCurrency(
          locale: 'en_US',
          name: currencyCode,
          decimalDigits: digits,
        );
  return format.format(amount);
}

final insightMonthPattern = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');
