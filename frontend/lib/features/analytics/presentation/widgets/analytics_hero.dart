import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/layout/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hero_gradient.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../dashboard/application/dashboard_controller.dart';
import '../../application/analytics_controller.dart';
import '../../domain/analytics_breakdown.dart';
import 'analytics_header_bar.dart';

/// Compact Stats header: the month picker, then the month's spend as the one
/// headline figure with its budget share and top category. Bleeds under the
/// status bar (the shell drops its top SafeArea on this tab). The expanded
/// shell keeps the flat [AnalyticsHeaderBar].
class AnalyticsHero extends ConsumerWidget {
  const AnalyticsHero({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(analyticsControllerProvider).value;
    final inset = pageInsetOf(context);
    final top = MediaQuery.paddingOf(context).top;

    return HeroGradient(
      padding: EdgeInsets.fromLTRB(inset, top + 10, inset, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state != null)
            _HeroMonthChip(
              label: monthLabel(state.month),
              onTap: () => pickAnalyticsMonth(context, ref, state),
            )
          else
            const ShimmerBox(height: 40, width: 150, radius: 999),
          const SizedBox(height: 6),
          if (state == null)
            const ShimmerBox(height: 64, width: 180, radius: 10)
          else
            _Headline(state: state),
        ],
      ),
    );
  }
}

class _Headline extends ConsumerWidget {
  final AnalyticsState state;
  const _Headline({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = state.data;
    final monthName = _monthName(state.month);
    final total = data?.total ?? 0;

    // Budget share only makes sense for the current month: the dashboard's
    // budget is this month's.
    int? budgetPct;
    final now = DateTime.now();
    final current = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    if (state.month == current) {
      final budget = ref.watch(dashboardViewProvider).value?.summary.budget;
      if (budget != null && budget.isSet) {
        budgetPct = (total / budget.amount * 100).round();
      }
    }

    BreakdownItem? top;
    for (final item in data?.items ?? const <BreakdownItem>[]) {
      if (top == null || item.amount > top.amount) top = item;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Spent in $monthName',
          style: AppTextStyles.muted.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(
            total,
            style: AppTextStyles.moneyDisplay(size: 48, color: AppColors.ink),
          ),
        ),
        if (budgetPct != null || top != null) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (budgetPct != null)
                _HeroChip('$budgetPct% of budget', lime: true),
              if (top != null) _HeroChip('${top.label} is your top category'),
            ],
          ),
        ],
      ],
    );
  }

  static String _monthName(String month) {
    final parts = month.split('-');
    if (parts.length != 2) return month;
    return DateFormat(
      'MMMM',
    ).format(DateTime(int.parse(parts[0]), int.parse(parts[1])));
  }
}

class _HeroChip extends StatelessWidget {
  final String label;
  final bool lime;
  const _HeroChip(this.label, {this.lime = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: lime ? AppColors.accent : AppColors.surface,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelStrong.copyWith(
          color: lime ? AppColors.onAccent : AppColors.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _HeroMonthChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _HeroMonthChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Month: $label. Change month',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelStrong.copyWith(fontSize: 14),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.ink,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
