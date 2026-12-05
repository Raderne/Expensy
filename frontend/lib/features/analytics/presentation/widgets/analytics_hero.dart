import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/layout/breakpoints.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hero_gradient.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../dashboard/application/dashboard_controller.dart';
import '../../application/analytics_controller.dart';
import '../../domain/analytics_breakdown.dart';
import 'analytics_header_bar.dart';

/// Compact Stats header: the same curved blue gradient as Home, List and
/// Profile, with the month picker and the month's spend as the one headline
/// figure. Bleeds under the status bar (the shell drops its top SafeArea on
/// this tab). The expanded shell keeps the flat [AnalyticsHeaderBar].
class AnalyticsHero extends ConsumerWidget {
  const AnalyticsHero({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(analyticsControllerProvider).value;
    final inset = pageInsetOf(context);
    final top = MediaQuery.paddingOf(context).top;

    return HeroGradient(
      padding: EdgeInsets.fromLTRB(inset, top + 10, inset, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Analytics',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleL.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              if (state != null)
                _HeroMonthChip(
                  label: monthLabel(state.month),
                  onTap: () => pickAnalyticsMonth(context, ref, state),
                )
              else
                const ShimmerBox(height: 34, width: 120, radius: 11),
            ],
          ),
          const SizedBox(height: 18),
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
    final current =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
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
          'SPENT IN ${monthName.toUpperCase()}',
          style: AppTextStyles.mutedSmall.copyWith(
            color: Colors.white.withValues(alpha: 0.62),
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(total, style: AppTextStyles.moneyDisplay(size: 40)),
        ),
        if (budgetPct != null || top != null) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (budgetPct != null) _HeroChip('$budgetPct% of budget'),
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
  const _HeroChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: AppTextStyles.mutedSmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 11.5,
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
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelStrong.copyWith(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Colors.white,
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
