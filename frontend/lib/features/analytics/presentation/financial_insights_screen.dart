import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/header_back_button.dart';
import '../../../core/widgets/island_toast.dart';
import '../../../core/widgets/shimmer_box.dart';
import '../../goals/application/goals_controller.dart';
import '../../goals/presentation/widgets/add_funds_sheet.dart';
import '../../profile/presentation/widgets/edit_sheet_shell.dart';
import '../../transactions/application/transactions_controller.dart';
import '../application/analytics_insights_controller.dart';
import '../data/analytics_repository.dart';
import '../domain/financial_insights.dart';
import 'widgets/insights_report.dart';

/// Full-screen financial review opened from Stats. Generates on first visit
/// and keeps the last report visible while a refresh is in flight.
class FinancialInsightsScreen extends ConsumerStatefulWidget {
  final String month;
  const FinancialInsightsScreen({super.key, required this.month});

  @override
  ConsumerState<FinancialInsightsScreen> createState() =>
      _FinancialInsightsScreenState();
}

class _FinancialInsightsScreenState
    extends ConsumerState<FinancialInsightsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !insightMonthPattern.hasMatch(widget.month)) return;
      final state = ref.read(analyticsInsightsControllerProvider(widget.month));
      if (state == null) {
        ref
            .read(analyticsInsightsControllerProvider(widget.month).notifier)
            .generate();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final valid = insightMonthPattern.hasMatch(widget.month);
    final state = valid
        ? ref.watch(analyticsInsightsControllerProvider(widget.month))
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Toolbar(
              month: widget.month,
              report: state?.value,
              busy: state?.isLoading ?? false,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/analytics');
                }
              },
              onRefresh: valid && !(state?.isLoading ?? false)
                  ? () => ref
                        .read(
                          analyticsInsightsControllerProvider(
                            widget.month,
                          ).notifier,
                        )
                        .generate(refresh: true)
                  : null,
            ),
            Expanded(child: _body(valid, state)),
          ],
        ),
      ),
    );
  }

  Widget _body(bool valid, AsyncValue<FinancialInsightsReport>? state) {
    if (!valid) {
      return const _MessageState(
        icon: Icons.error_outline_rounded,
        title: 'That month is not valid',
        body: 'Go back and pick a month from Stats.',
      );
    }
    final report = state?.asData?.value ?? state?.value;
    if (report != null) {
      return _ReportScroll(
        report: report,
        refreshing: state?.isLoading ?? false,
        refreshFailed: (state?.hasError ?? false),
        onOpportunity: (o) => _openOpportunity(context, o),
        onNextMove: (move) => _openNextMove(context, move),
      );
    }
    if (state is AsyncError<FinancialInsightsReport>) {
      return _ErrorState(
        error: state.error,
        onRetry: () => ref
            .read(analyticsInsightsControllerProvider(widget.month).notifier)
            .generate(refresh: true),
      );
    }
    return const _LoadingState();
  }

  void _openOpportunity(BuildContext context, InsightOpportunity o) {
    if (o.target == InsightActionTarget.transactions) {
      ref
          .read(transactionsControllerProvider.notifier)
          .applyFilters(
            o.categoryId == null
                ? TransactionFilters.none
                : TransactionFilters(categoryId: o.categoryId),
          );
    }
    context.go(insightPath(o.target));
  }

  Future<void> _openNextMove(BuildContext context, InsightNextMove move) async {
    final goals = ref.read(goalsControllerProvider).value ?? const [];
    final matches = goals.where((g) => g.id == move.goalId);
    if (matches.isEmpty) {
      context.go(insightPath(InsightActionTarget.goals));
      return;
    }
    final ok = await showEditSheet<bool>(
      context,
      (_) => AddFundsSheet(goal: matches.first, initialAmount: move.amount),
    );
    if (ok == true) IslandToast.show('Added to ${matches.first.name}');
  }
}

class _Toolbar extends StatelessWidget {
  final String month;
  final FinancialInsightsReport? report;
  final bool busy;
  final VoidCallback onBack;
  final VoidCallback? onRefresh;

  const _Toolbar({
    required this.month,
    required this.report,
    required this.busy,
    required this.onBack,
    required this.onRefresh,
  });

  String get _title {
    final parts = month.split('-');
    final m = parts.length == 2 ? int.tryParse(parts[1]) : null;
    final y = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    if (m == null || y == null) return 'Monthly review';
    return '${DateFormat.MMMM().format(DateTime(y, m))} review';
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    final subtitle = busy
        ? 'Writing…'
        : r == null
        ? 'AI review'
        : '${insightsWrittenLabel(r.generatedAt, DateTime.now())}${r.commentaryAvailable ? ' · AI' : ''}';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        pageInsetOf(context),
        8,
        pageInsetOf(context),
        4,
      ),
      child: Row(
        children: [
          HeaderBackButton.onSurface(onTap: onBack),
          Expanded(
            child: Column(
              children: [
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleM.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.muted.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            enabled: onRefresh != null,
            label: 'Refresh review',
            excludeSemantics: true,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onRefresh,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: busy
                      ? Padding(
                          padding: const EdgeInsets.all(13),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.ink,
                          ),
                        )
                      : Icon(
                          Icons.refresh_rounded,
                          color: AppColors.ink,
                          size: 22,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportScroll extends ConsumerWidget {
  final FinancialInsightsReport report;
  final bool refreshing;
  final bool refreshFailed;
  final ValueChanged<InsightOpportunity> onOpportunity;
  final ValueChanged<InsightNextMove> onNextMove;

  const _ReportScroll({
    required this.report,
    required this.refreshing,
    required this.refreshFailed,
    required this.onOpportunity,
    required this.onNextMove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalId = report.nextMove?.goalId;
    final goals = ref.watch(goalsControllerProvider).value ?? const [];
    final goal = goals.where((g) => g.id == goalId).firstOrNull;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        pageInsetOf(context),
        10,
        pageInsetOf(context),
        32,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (refreshFailed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'The latest refresh failed. This is the previous review.',
                      style: AppTextStyles.body,
                    ),
                  ),
                InsightsReportBody(
                  report: report,
                  onOpportunity: onOpportunity,
                  onNextMove: onNextMove,
                  nextMoveColor: goal?.colorValue,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        pageInsetOf(context),
        8,
        pageInsetOf(context),
        24,
      ),
      children: [
        Text(
          'Reading your month: spending, notes, bills and goals…',
          style: AppTextStyles.body.copyWith(height: 1.4),
        ),
        const SizedBox(height: 18),
        const Shimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(height: 150, radius: 28),
              SizedBox(height: 14),
              ShimmerBox(height: 170, radius: 24),
              SizedBox(height: 12),
              ShimmerBox(height: 120, radius: 24),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final code = error is AnalyticsApiException
        ? (error as AnalyticsApiException).code
        : null;
    final (
      IconData icon,
      String title,
      String body,
      bool canRetry,
    ) = switch (code) {
      'INSUFFICIENT_DATA' => (
        Icons.receipt_long_rounded,
        'Not enough to analyse yet',
        'Add income or an expense this month and try again.',
        false,
      ),
      _ => (
        Icons.error_outline_rounded,
        'Couldn’t generate insights',
        'Something went wrong. Please try again.',
        true,
      ),
    };
    return _MessageState(
      icon: icon,
      title: title,
      body: body,
      onRetry: canRetry ? onRetry : null,
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;

  const _MessageState({
    required this.icon,
    required this.title,
    required this.body,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: AppColors.inkLight),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTextStyles.bodyStrong,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(body, textAlign: TextAlign.center, style: AppTextStyles.body),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  'Try again',
                  style: AppTextStyles.labelStrong.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
