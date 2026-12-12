import 'package:flutter/material.dart';

import '../money.dart';

export '../money.dart';

/// Hero money figure: whole dirhams at full size, cents and currency smaller
/// and raised, so the number that matters reads first (`5,750` then `.00 DH`).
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
    final cut = full.indexOf(showCents ? '.' : '\u00A0');
    final whole = full.substring(0, cut);
    final small = full.substring(cut);
    final size = style.fontSize ?? 38;

    return Semantics(
      label: full,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(whole, maxLines: 1, style: style),
          Padding(
            padding: EdgeInsets.only(top: size * 0.1, left: 1),
            child: Text(
              small,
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
