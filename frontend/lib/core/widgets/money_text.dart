import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// True minus sign (U+2212). Same width as "+", unlike the hyphen.
const String kMinus = '−';

/// Formats [value] as en_US currency with a true minus sign for negatives,
/// e.g. `−$350.59`. Pass [signed] to also prefix positives with `+`.
String formatMoney(double value, {bool signed = false, int decimalDigits = 2}) {
  final money = NumberFormat.simpleCurrency(
    locale: 'en_US',
    decimalDigits: decimalDigits,
  );
  final body = money.format(value.abs());
  if (value < 0) return '$kMinus$body';
  return signed ? '+$body' : body;
}

/// Hero money figure: whole dollars at full size, cents smaller and raised,
/// so the number that matters reads first (`$5,750` then `.00`).
///
/// [style] should be a display style such as `AppTextStyles.moneyDisplay()`.
/// Screen readers get the plain formatted amount.
class MoneyText extends StatelessWidget {
  final double value;
  final TextStyle style;
  final bool showCents;

  const MoneyText(
    this.value, {
    super.key,
    required this.style,
    this.showCents = true,
  });

  @override
  Widget build(BuildContext context) {
    final full = formatMoney(value, decimalDigits: showCents ? 2 : 0);
    final dot = showCents ? full.lastIndexOf('.') : -1;
    final whole = dot >= 0 ? full.substring(0, dot) : full;
    final cents = dot >= 0 ? full.substring(dot) : '';
    final size = style.fontSize ?? 38;

    return Semantics(
      label: full,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(whole, maxLines: 1, style: style),
          if (cents.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: size * 0.1, left: 1),
              child: Text(
                cents,
                maxLines: 1,
                style: style.copyWith(
                  fontSize: size * 0.52,
                  letterSpacing: 0,
                  color: style.color?.withValues(alpha: 0.82),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
