import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'category_avatar.dart';
import 'money_text.dart';

/// A single transaction row: category avatar + note/category + signed amount.
/// Amount is positive for income (green) and negative for expense (ink).
///
/// The note leads when there is one ("Lunch"), since that's what people
/// remember; the category name sits underneath. Without a note the category
/// name is the title.
class TxRow extends StatelessWidget {
  /// Category name.
  final String label;
  final String? note;
  final double amount;

  /// System category key (`food`, `shop`, …) — picks the icon.
  final String categoryKey;
  final String categoryAbbr;
  final Color categoryColor;
  final Color categoryBg;

  /// When true, the row shows a subtle "not yet synced" cue (a small clock by
  /// the label) and the whole row is dimmed slightly.
  final bool pending;

  /// Portion of this expense owed by others — shows a "you're owed X" badge.
  final double sharedOwedTotal;

  /// When true, renders a "Reimbursement" tag instead of the income styling.
  final bool isReimbursement;

  /// What was paid in another currency, like "$24".
  final String? original;

  const TxRow({
    super.key,
    required this.label,
    required this.amount,
    required this.categoryAbbr,
    required this.categoryColor,
    required this.categoryBg,
    this.categoryKey = '',
    this.note,
    this.pending = false,
    this.sharedOwedTotal = 0,
    this.isReimbursement = false,
    this.original,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = amount >= 0;
    final money = moneyFormat();
    final sign = isIncome ? '+' : kMinus;
    final formatted = '$sign${money.format(amount.abs())}';
    final hasNote = note != null && note!.trim().isNotEmpty;
    final title = hasNote ? note!.trim() : label;
    final detail = [if (hasNote) label, ?original].join(' · ');

    return Opacity(
      opacity: pending ? 0.6 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            CategoryAvatar(
              categoryKey: categoryKey,
              abbr: categoryAbbr,
              color: categoryColor,
              bgTint: categoryBg,
              radius: 14,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (pending) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: AppColors.inkLight,
                        ),
                      ],
                    ],
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: AppTextStyles.muted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (sharedOwedTotal > 0) ...[
                    const SizedBox(height: 4),
                    _Badge(
                      icon: Icons.call_split_rounded,
                      label: "You're owed ${money.format(sharedOwedTotal)}",
                      color: AppColors.accent,
                    ),
                  ] else if (isReimbursement) ...[
                    const SizedBox(height: 4),
                    const _Badge(
                      icon: Icons.south_west_rounded,
                      label: 'Reimbursement',
                      color: AppColors.success,
                    ),
                  ],
                ],
              ),
            ),
            Text(
              formatted,
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isIncome ? AppColors.success : AppColors.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Badge({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.mutedSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}
