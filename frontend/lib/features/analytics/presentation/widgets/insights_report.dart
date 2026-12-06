import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/financial_insights.dart';

/// The monthly review, top to bottom: verdict, where to save, what's coming
/// up, one goal move, one thing going well, then the numbers on request.
/// Every amount is the server's; only the wording comes from the model.
class InsightsReportBody extends StatelessWidget {
  final FinancialInsightsReport report;
  final ValueChanged<InsightOpportunity> onOpportunity;
  final ValueChanged<InsightNextMove> onNextMove;

  /// The goal's own color for the next-move block, when known.
  final Color? nextMoveColor;

  const InsightsReportBody({
    super.key,
    required this.report,
    required this.onOpportunity,
    required this.onNextMove,
    this.nextMoveColor,
  });

  @override
  Widget build(BuildContext context) {
    final money = report.currencyCode;
    final move = report.nextMove;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VerdictBlock(verdict: report.verdict),
        if (report.opportunities.isNotEmpty) ...[
          const _SectionTitle('Where you could save'),
          for (final o in report.opportunities)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _OpportunityCard(
                opportunity: o,
                currencyCode: money,
                onTap: () => onOpportunity(o),
              ),
            ),
        ],
        if (report.comingUp.isNotEmpty) ...[
          const _SectionTitle('Coming up'),
          _ComingUpCard(items: report.comingUp, currencyCode: money),
        ],
        if (move != null) ...[
          const _SectionTitle('Your next move'),
          _NextMoveBlock(
            move: move,
            currencyCode: money,
            color: nextMoveColor ?? AppColors.primary,
            onTap: () => onNextMove(move),
          ),
        ],
        if (report.goingWell != null) ...[
          const _SectionTitle('Going well'),
          _GoingWell(text: report.goingWell!),
        ],
        const SizedBox(height: 14),
        _Numbers(report: report),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            report.commentaryAvailable
                ? 'Figures are calculated by Expensy. The wording is AI-generated and can be wrong. Not investment, tax or legal advice.'
                : 'AI commentary is unavailable right now, so Expensy wrote this from your figures. Not investment, tax or legal advice.',
            textAlign: TextAlign.center,
            style: AppTextStyles.muted.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 12),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppTextStyles.titleM.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _VerdictBlock extends StatelessWidget {
  final InsightVerdict verdict;
  const _VerdictBlock({required this.verdict});

  static const _amber = Color(0xFFFBBF24);
  static const _coral = Color(0xFFFF6B6B);

  @override
  Widget build(BuildContext context) {
    final fill = switch (verdict.tone) {
      InsightVerdictTone.strong => AppColors.accent,
      InsightVerdictTone.steady => AppColors.primary,
      InsightVerdictTone.watch => _amber,
      InsightVerdictTone.over => _coral,
    };
    final ink = AppColors.onFill(fill);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (verdict.label.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: ink.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                verdict.label,
                style: AppTextStyles.labelStrong.copyWith(
                  color: ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            verdict.headline,
            style: AppTextStyles.titleL.copyWith(
              color: ink,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.4,
            ),
          ),
          if (verdict.detail.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              verdict.detail,
              style: AppTextStyles.bodyStrong.copyWith(
                color: ink.withValues(alpha: 0.78),
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OpportunityCard extends StatelessWidget {
  final InsightOpportunity opportunity;
  final String currencyCode;
  final VoidCallback onTap;

  const _OpportunityCard({
    required this.opportunity,
    required this.currencyCode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final o = opportunity;
    final (Color tile, IconData icon) = switch (o.kind) {
      InsightOpportunityKind.bill => (
        AppColors.categories['subscriptions']!.color,
        Icons.autorenew_rounded,
      ),
      InsightOpportunityKind.habit => (
        AppColors.categories['food']!.color,
        Icons.repeat_rounded,
      ),
      InsightOpportunityKind.group => (
        AppColors.categories['fun']!.color,
        Icons.layers_rounded,
      ),
      InsightOpportunityKind.category => (
        AppColors.categories['travel']!.color,
        Icons.trending_up_rounded,
      ),
    };
    final saving = formatInsightMoney(o.monthlySaving, currencyCode);
    final savingLabel = o.isCeiling ? 'up to $saving/mo' : '~$saving/mo';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tile,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 22, color: AppColors.onFill(tile)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  o.title,
                  style: AppTextStyles.titleS.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (o.monthlySaving > 0)
                Text(
                  savingLabel,
                  style: AppTextStyles.titleS.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            o.detail,
            style: AppTextStyles.body.copyWith(
              color: const Color(0xFFC9C8D3),
              height: 1.45,
            ),
          ),
          if (o.chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final chip in o.chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      chip.amount == null
                          ? chip.label
                          : '${chip.label} · ${formatInsightMoney(chip.amount!, currencyCode)}',
                      style: AppTextStyles.labelStrong.copyWith(fontSize: 12),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _BlockButton(
            label: o.actionLabel,
            background: AppColors.surfaceAlt,
            foreground: AppColors.ink,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _ComingUpCard extends StatelessWidget {
  final List<InsightComingUp> items;
  final String currencyCode;
  const _ComingUpCard({required this.items, required this.currencyCode});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: i == items.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: AppColors.surfaceAlt)),
              ),
              child: _ComingUpRow(item: items[i], currencyCode: currencyCode),
            ),
        ],
      ),
    );
  }
}

class _ComingUpRow extends StatelessWidget {
  final InsightComingUp item;
  final String currencyCode;
  const _ComingUpRow({required this.item, required this.currencyCode});

  @override
  Widget build(BuildContext context) {
    final due = item.dueAt;
    final when = due == null ? '' : DateFormat('MMM d').format(due.toUtc());
    final amount = formatInsightMoney(item.amount, currencyCode);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.label,
                style: AppTextStyles.titleS.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                item.isIncome ? '$when · expected' : when,
                style: AppTextStyles.muted,
              ),
            ],
          ),
        ),
        Text(
          item.isIncome ? '+$amount' : amount,
          style: AppTextStyles.titleS.copyWith(
            fontWeight: FontWeight.w800,
            color: item.isIncome ? AppColors.success : AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _NextMoveBlock extends StatelessWidget {
  final InsightNextMove move;
  final String currencyCode;
  final Color color;
  final VoidCallback onTap;

  const _NextMoveBlock({
    required this.move,
    required this.currencyCode,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.onFill(color);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            move.title,
            style: AppTextStyles.titleS.copyWith(
              color: ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            move.detail,
            style: AppTextStyles.bodyStrong.copyWith(
              color: ink.withValues(alpha: 0.86),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          _BlockButton(
            label:
                'Add ${formatInsightMoney(move.amount, currencyCode)} to ${move.goalName}',
            background: AppColors.ground,
            foreground: Colors.white,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _GoingWell extends StatelessWidget {
  final String text;
  const _GoingWell({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 18,
              color: AppColors.onAccent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                text,
                style: AppTextStyles.body.copyWith(
                  color: const Color(0xFFC9C8D3),
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Collapsed by default: the figures behind the review.
class _Numbers extends StatefulWidget {
  final FinancialInsightsReport report;
  const _Numbers({required this.report});

  @override
  State<_Numbers> createState() => _NumbersState();
}

class _NumbersState extends State<_Numbers> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final card = report.scorecard;
    final money = report.currencyCode;
    final kept = card.savingsRatePct;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'The numbers',
                          style: AppTextStyles.titleS.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.expand_more_rounded,
                          color: AppColors.inkLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Figure(
                          'Income',
                          formatInsightMoney(card.income, money),
                        ),
                        _Figure(
                          'Spending',
                          formatInsightMoney(card.expenses, money),
                        ),
                        _Figure('Kept', formatInsightMoney(card.net, money)),
                        if (kept != null)
                          _Figure('Kept of income', '${kept.round()}%'),
                        if (card.budgetAmount != null && card.budgetPct != null)
                          _Figure(
                            'Budget used',
                            '${card.budgetPct!.round()}% of ${formatInsightMoney(card.budgetAmount!, money)}',
                          ),
                        if (report.categoryChanges.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text('Top categories', style: AppTextStyles.muted),
                          for (final c in report.categoryChanges.take(3))
                            _Figure(
                              c.label,
                              '${formatInsightMoney(c.amount, money)} · ${c.sharePct.round()}%',
                            ),
                        ],
                        if (report.trend.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text('Six-month net', style: AppTextStyles.muted),
                          const SizedBox(height: 8),
                          _Trend(report: report),
                        ],
                        if (report.dataCoverage.limitations.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          for (final line in report.dataCoverage.limitations)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(line, style: AppTextStyles.muted),
                            ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final String label;
  final String value;
  const _Figure(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.body)),
          Text(value, style: AppTextStyles.bodyStrong),
        ],
      ),
    );
  }
}

class _Trend extends StatelessWidget {
  final FinancialInsightsReport report;
  const _Trend({required this.report});

  @override
  Widget build(BuildContext context) {
    final points = report.trend;
    final maxAbs = points.fold<double>(
      0,
      (max, point) => point.net.abs() > max ? point.net.abs() : max,
    );
    final summary = points
        .map(
          (point) =>
              '${_monthShort(point.month)} net ${formatInsightMoney(point.net, report.currencyCode)}',
        )
        .join(', ');
    return Semantics(
      label: 'Net by month. $summary',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final point in points)
              Expanded(
                child: _TrendBar(point: point, maxAbs: maxAbs),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrendBar extends StatelessWidget {
  final InsightTrendPoint point;
  final double maxAbs;
  const _TrendBar({required this.point, required this.maxAbs});

  @override
  Widget build(BuildContext context) {
    final fraction = maxAbs == 0
        ? 0.0
        : (point.net.abs() / maxAbs).clamp(0.0, 1.0);
    final positive = point.net >= 0;
    final color = !point.hasActivity
        ? AppColors.surfaceAlt
        : positive
        ? AppColors.accent
        : AppColors.danger;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: 72,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: 6 + 60 * fraction,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(_monthShort(point.month), style: AppTextStyles.mutedSmall),
        ],
      ),
    );
  }
}

class _BlockButton extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _BlockButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelStrong.copyWith(
                  color: foreground,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _monthShort(String month) {
  final parts = month.split('-');
  if (parts.length != 2) return month;
  final year = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (year == null || m == null) return month;
  return DateFormat.MMM().format(DateTime.utc(year, m));
}
