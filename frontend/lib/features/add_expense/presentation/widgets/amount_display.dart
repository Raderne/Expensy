import 'package:flutter/material.dart';

import '../../../../core/models/category.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/category_avatar.dart';

/// Formats a raw numeric string with thousand-separator commas.
/// Preserves a trailing decimal point and any decimal digits as-is so the
/// numpad input feels live while the user is typing (e.g. "1000." stays "1,000.").
String _formatAmount(String raw) {
  if (raw.isEmpty) return raw;
  final dotIndex = raw.indexOf('.');
  final intPart = dotIndex >= 0 ? raw.substring(0, dotIndex) : raw;
  final decPart = dotIndex >= 0 ? raw.substring(dotIndex) : '';
  final formatted = intPart.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  return '$formatted$decPart';
}

/// The amount as a solid color block: violet until a category is picked, then
/// that category's color, so the choice reads as confirmed at a glance.
///
/// Top row: the category badge (or "Pick a category"). Middle: the big amount.
/// Bottom: [impact] — what this expense does to the month (optional).
class AmountDisplay extends StatelessWidget {
  final String value;
  final Category? category;

  /// One line under the amount, e.g. "Leaves $1,826.01 · about $70 a day".
  final String? impact;

  const AmountDisplay({
    super.key,
    required this.value,
    this.category,
    this.impact,
  });

  @override
  Widget build(BuildContext context) {
    final cat = category;
    final fill = cat?.colorValue ?? AppColors.primary;
    final fg = AppColors.onFill(fill);
    final shown = value.isEmpty ? '0' : _formatAmount(value);
    final dot = shown.indexOf('.');
    final whole = dot >= 0 ? shown.substring(0, dot) : shown;
    final cents = dot >= 0 ? shown.substring(dot) : '';
    final dim = value.isEmpty ? 0.5 : 1.0;

    TextStyle big(double size) => AppTextStyles.moneyDisplay(
      size: size,
      color: fg.withValues(alpha: dim),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          cat == null
                              ? Icons.touch_app_rounded
                              : kCategoryIcons[cat.key] ?? Icons.label_rounded,
                          size: 14,
                          color: fg,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            cat?.label ?? 'Pick a category',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelStrong.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Today',
                  style: AppTextStyles.label.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Semantics(
              label: 'Amount \$${value.isEmpty ? '0' : value}',
              liveRegion: true,
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('\$', style: big(32)),
                    const SizedBox(width: 2),
                    Text(whole, style: big(60)),
                    Text(cents, style: big(32)),
                  ],
                ),
              ),
            ),
            if (impact != null) ...[
              const SizedBox(height: 6),
              Text(
                impact!,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
