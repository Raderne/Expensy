import 'package:flutter/foundation.dart';

import '../../../core/money.dart';

/// What the server read off a receipt photo.
@immutable
class ReceiptScan {
  /// Dirhams; an estimate when the receipt is in another [currency].
  final double amount;
  final double originalAmount;
  final String currency;

  /// Filled when it was unclear which printed amount was paid.
  final List<({String label, double amount})> options;

  final DateTime? date;
  final String note;
  final String? categoryId;

  const ReceiptScan({
    required this.amount,
    required this.originalAmount,
    required this.currency,
    required this.note,
    this.options = const [],
    this.date,
    this.categoryId,
  });

  bool get isForeign => currency != kBaseCurrency;

  factory ReceiptScan.fromJson(Map<String, dynamic> json) => ReceiptScan(
    amount: (json['amount'] as num).toDouble(),
    originalAmount: (json['originalAmount'] as num).toDouble(),
    currency: json['currency'] as String,
    options: [
      for (final o
          in (json['options'] as List<dynamic>).cast<Map<String, dynamic>>())
        (label: o['label'] as String, amount: (o['amount'] as num).toDouble()),
    ],
    date: DateTime.tryParse(json['date'] as String? ?? ''),
    note: json['note'] as String,
    categoryId: json['categoryId'] as String?,
  );
}

enum ReceiptProblem { unreadable, offline, unavailable, dailyLimit }

class ReceiptException implements Exception {
  final ReceiptProblem problem;
  const ReceiptException(this.problem);
}

/// Where a receipt scan stands on the New expense form.
@immutable
sealed class ReceiptStep {
  const ReceiptStep();
}

class NoReceipt extends ReceiptStep {
  const NoReceipt();
}

class ReadingReceipt extends ReceiptStep {
  final Uint8List photo;
  const ReadingReceipt(this.photo);
}

class ReceiptFailed extends ReceiptStep {
  final Uint8List photo;
  final ReceiptProblem problem;
  const ReceiptFailed(this.photo, this.problem);
}

class ReceiptDone extends ReceiptStep {
  final Uint8List photo;
  final ReceiptScan scan;
  const ReceiptDone(this.photo, this.scan);
}
