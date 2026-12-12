import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/budget_pace.dart';
import '../../domain/dashboard_summary.dart';

/// Home hero. With a budget set it answers "how much can I still spend?":
/// what's left this month, the daily allowance, and a pace bar. Without one
/// it falls back to this month's net with income / expenses tiles.
class BalanceCard extends StatelessWidget {
  final DashboardSummary summary;

  /// Lay the card out horizontally — headline on the left, detail beside it —
  /// instead of stacking. Used by the expanded header band, where height is
  /// the scarce dimension and width is not.
  final bool wide;

  /// Clock for the pace math; tests pin it.
  final DateTime? now;

  const BalanceCard({
    super.key,
    required this.summary,
    this.wide = false,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.simpleCurrency(locale: 'en_US');
    final today = now ?? DateTime.now();
    final pace = summary.budget.isSet
        ? BudgetPace.of(summary.budget, today)
        : null;

    final Widget headline;
    final Widget detail;
    if (pace != null) {
      headline = _BudgetHeadline(pace: pace, month: today, money: money);
      detail = _PaceDetail(pace: pace, summary: summary);
    } else {
      headline = _NetHeadline(summary: summary, money: money);
      detail = _StatBoxes(summary: summary, money: money);
    }

    // The violet brand block: the one solid hero on Home.
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(28),
      ),
      child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 5, child: headline),
                    const SizedBox(width: 18),
                    Expanded(flex: 4, child: detail),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    headline,
                    SizedBox(height: pace != null ? 14 : 16),
                    detail,
                  ],
                ),
    );
  }
}

// ── Shared bits ──────────────────────────────────────────────────────────────

// 92% white keeps small text above 4.5:1 on the violet block.
TextStyle get _eyebrow => AppTextStyles.mutedSmall.copyWith(
  color: Colors.white.withValues(alpha: 0.92),
  fontWeight: FontWeight.w700,
  letterSpacing: 0.9,
);

TextStyle get _onHeroMuted => AppTextStyles.mutedSmall.copyWith(
  color: Colors.white.withValues(alpha: 0.92),
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
);

// ── Budget mode ──────────────────────────────────────────────────────────────

class _BudgetHeadline extends StatelessWidget {
  final BudgetPace pace;
  final DateTime month;
  final NumberFormat money;

  const _BudgetHeadline({
    required this.pace,
    required this.month,
    required this.money,
  });

  @override
  Widget build(BuildContext context) {
    final monthName = DateFormat('MMMM').format(month).toUpperCase();
    final whole = NumberFormat.simpleCurrency(
      locale: 'en_US',
      decimalDigits: 0,
    );

    final String sub;
    if (pace.isOver) {
      sub =
          'Over your ${whole.format(pace.budget)} budget for '
          '${DateFormat('MMMM').format(month)}';
    } else if (pace.daysAfterToday == 0) {
      sub = 'Last day of the month';
    } else if (pace.billsDue > 0) {
      final bills = whole.format(pace.billsDue);
      sub = pace.free > 0
          ? 'About ${whole.format(pace.dailyAllowance)} a day, after $bills for bills'
          : 'The rest is needed for $bills in bills';
    } else {
      final days = pace.daysAfterToday;
      sub =
          'About ${whole.format(pace.dailyAllowance)} a day for the next '
          '$days ${days == 1 ? 'day' : 'days'}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                pace.isOver ? 'OVER BUDGET BY' : 'LEFT TO SPEND IN $monthName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _eyebrow,
              ),
            ),
            const SizedBox(width: 8),
            pace.onPace
                ? const _Chip(
                    icon: Icons.check_rounded,
                    label: 'On pace',
                    tone: _ChipTone.good,
                  )
                : const _Chip(
                    icon: Icons.trending_up_rounded,
                    label: 'Over pace',
                    tone: _ChipTone.warn,
                  ),
          ],
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(
            pace.left.abs(),
            style: AppTextStyles.moneyDisplay(
              size: 48,
              color: pace.isOver ? const Color(0xFFFFD3C2) : Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          sub,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _onHeroMuted,
        ),
      ],
    );
  }
}

class _PaceDetail extends StatelessWidget {
  final BudgetPace pace;
  final DashboardSummary summary;

  const _PaceDetail({required this.pace, required this.summary});

  @override
  Widget build(BuildContext context) {
    final whole = NumberFormat.simpleCurrency(
      locale: 'en_US',
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label:
              '${whole.format(pace.spent)} spent of ${whole.format(pace.budget)}. '
              'Pace is ${whole.format(pace.paceAmount)} by today.',
          excludeSemantics: true,
          child: _PaceBar(pace: pace),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: Text(
                '${whole.format(pace.spent)} spent',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _onHeroMuted,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Pace ${whole.format(pace.paceAmount)} by today',
              maxLines: 1,
              style: _onHeroMuted,
            ),
          ],
        ),
        const SizedBox(height: 10),
        // One line, never wrapping: the collapsing hero has a fixed height, so a
        // second chip row would push the greeting under the status bar.
        Row(
          children: [
            Flexible(
              child: _Chip(
                label: 'Total balance ${whole.format(summary.balance)}',
              ),
            ),
            if (summary.income > 0) ...[
              const SizedBox(width: 6),
              Flexible(
                child: _Chip(label: '+${whole.format(summary.income)} in'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PaceBar extends StatelessWidget {
  final BudgetPace pace;
  const _PaceBar({required this.pace});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        return SizedBox(
          height: 16,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.onBlock.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: pace.spentFraction),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, f, _) => Container(
                  width: w * f,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: Colors.white,
                  ),
                ),
              ),
              // Even-pace marker.
              Positioned(
                left: (w * pace.paceFraction - 1.5).clamp(0.0, w - 3),
                child: Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

enum _ChipTone { neutral, good, warn }

class _Chip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final _ChipTone tone;

  const _Chip({this.icon, required this.label, this.tone = _ChipTone.neutral});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      _ChipTone.good => (AppColors.accent, AppColors.onAccent),
      _ChipTone.warn => (AppColors.categories['food']!.color, AppColors.onBlock),
      _ChipTone.neutral => (
        AppColors.onBlock.withValues(alpha: 0.24),
        Colors.white,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.mutedSmall.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── No-budget mode ───────────────────────────────────────────────────────────

class _NetHeadline extends StatelessWidget {
  final DashboardSummary summary;
  final NumberFormat money;

  const _NetHeadline({required this.summary, required this.money});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('NET THIS MONTH', style: _eyebrow),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(
            summary.net,
            style: AppTextStyles.moneyDisplay(size: 48),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          // Same wording as Profile, so the two screens agree.
          'Total balance ${money.format(summary.balance)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _onHeroMuted,
        ),
      ],
    );
  }
}

class _StatBoxes extends StatelessWidget {
  final DashboardSummary summary;
  final NumberFormat money;

  const _StatBoxes({required this.summary, required this.money});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _StatBox(label: 'INCOME', amount: summary.income, money: money),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _StatBox(
          label: 'EXPENSES',
          amount: summary.expenses,
          money: money,
        ),
      ),
    ],
  );
}

class _StatBox extends StatelessWidget {
  final String label;
  final double amount;
  final NumberFormat money;

  const _StatBox({
    required this.label,
    required this.amount,
    required this.money,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.onBlock.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.mutedSmall.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              money.format(amount),
              maxLines: 1,
              style: AppTextStyles.titleS.copyWith(
                color: Colors.white,
                fontSize: 16.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
