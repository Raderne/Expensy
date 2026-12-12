import 'package:flutter/foundation.dart';

import '../../../core/money.dart';

enum OccurrenceType { income, expense }

/// A due recurring income/expense awaiting the user's confirm-or-postpone
/// decision. Mirrors the backend `PendingOccurrenceDto`.
@immutable
class PendingOccurrence {
  final String id;
  final OccurrenceType type;
  final String label;

  /// Dirhams, always positive; the sign is implied by [type]. An estimate when
  /// the bill is in another [currency].
  final double amount;

  /// The bill's own price, in [currency].
  final double originalAmount;
  final String currency;

  /// The canonical schedule day this occurrence belongs to (never changes on
  /// postpone). Shown to the user as "due on …".
  final DateTime scheduledFor;

  /// When the prompt is currently due (moves forward on postpone).
  final DateTime dueAt;

  final String categoryKey;
  final String categoryColor;

  const PendingOccurrence({
    required this.id,
    required this.type,
    required this.label,
    required this.amount,
    double? originalAmount,
    this.currency = kBaseCurrency,
    required this.scheduledFor,
    required this.dueAt,
    required this.categoryKey,
    required this.categoryColor,
  }) : originalAmount = originalAmount ?? amount;

  bool get isForeign => currency != kBaseCurrency;

  bool get isIncome => type == OccurrenceType.income;

  factory PendingOccurrence.fromJson(Map<String, dynamic> json) =>
      PendingOccurrence(
        id: json['id'] as String,
        type: (json['type'] as String) == 'income'
            ? OccurrenceType.income
            : OccurrenceType.expense,
        label: json['label'] as String,
        amount: (json['amount'] as num).toDouble(),
        originalAmount: (json['originalAmount'] as num?)?.toDouble(),
        currency: json['currency'] as String? ?? kBaseCurrency,
        scheduledFor: DateTime.parse(json['scheduledFor'] as String),
        dueAt: DateTime.parse(json['dueAt'] as String),
        categoryKey: json['categoryKey'] as String? ?? '',
        categoryColor: json['categoryColor'] as String? ?? '',
      );
}
