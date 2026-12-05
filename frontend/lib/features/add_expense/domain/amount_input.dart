import 'package:flutter/services.dart';

/// Rules for the typed amount field (the phone's number keyboard).
///
///   - Digits with at most one decimal separator, "." or "," (keyboards in
///     comma locales type ","), stored as ".".
///   - At most 7 whole digits and 2 decimals.
///   - Empty means "0", so the form reads as untouched.
class AmountInput {
  AmountInput._();

  static final RegExp _allowed = RegExp(r'^\d{0,7}([.,]\d{0,2})?$');

  /// Rejects any edit that would break the rules, keeping the previous text.
  static final TextInputFormatter formatter = TextInputFormatter.withFunction(
    (oldValue, newValue) =>
        _allowed.hasMatch(newValue.text) ? newValue : oldValue,
  );

  /// Field text to the stored amount string.
  static String normalize(String text) {
    final t = text.trim().replaceAll(',', '.');
    return t.isEmpty ? '0' : t;
  }

  static double parse(String current) => double.tryParse(current) ?? 0;

  static bool isValid(String current) => parse(current) > 0;
}
