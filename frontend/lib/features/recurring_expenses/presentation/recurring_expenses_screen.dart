import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/category_avatar.dart';
import '../../../core/widgets/manage_list.dart';
import '../../analytics/application/analytics_controller.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../profile/presentation/widgets/edit_sheet_shell.dart';
import '../../recurring_confirmations/application/pending_occurrences_controller.dart';
import '../../recurring_confirmations/presentation/confirmation_queue.dart';
import '../../transactions/application/transactions_controller.dart';
import '../application/recurring_expenses_controller.dart';
import '../application/upcoming_bills_controller.dart';
import '../data/recurring_expenses_repository.dart';
import '../domain/recurrence.dart';
import '../domain/recurring_expense.dart';
import 'widgets/edit_recurring_expense_sheet.dart';

class RecurringExpensesScreen extends ConsumerWidget {
  const RecurringExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recurringExpensesControllerProvider);
    final rules = async.value ?? const <RecurringExpense>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ManageHeader(
                title: 'Recurring expenses',
                addLabel: 'Add subscription',
                onAdd: () => _openAdd(context, ref),
              ),
            ),
            if (rules.isNotEmpty)
              SliverToBoxAdapter(child: _TotalBlock(rules: rules)),
            async.when(
              loading: () => const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              ),
              error: (_, _) => SliverFillRemaining(
                child: Center(
                  child: TextButton(
                    onPressed: () =>
                        ref.invalidate(recurringExpensesControllerProvider),
                    child: const Text('Retry'),
                  ),
                ),
              ),
              data: (rules) => SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  pageInsetOf(context),
                  12,
                  pageInsetOf(context),
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList.list(
                  children: [
                    if (rules.isEmpty)
                      const ManageEmptyState(
                        icon: Icons.autorenew_rounded,
                        title: 'No recurring expenses yet',
                        body:
                            'Add Netflix, Spotify, gym, or any subscription that posts on a schedule.',
                      )
                    else
                      ...rules.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _RuleCard(
                            rule: r,
                            onEdit: () => _openEdit(context, r),
                            onToggle: () => _toggleActive(ref, r),
                            onDelete: () => _confirmDelete(context, ref, r),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    ManageAddTile(
                      label: 'Add subscription',
                      onTap: () => _openAdd(context, ref),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAdd(BuildContext context, WidgetRef ref) async {
    final ok = await showEditSheet<bool>(
      context,
      (_) => const EditRecurringExpenseSheet(),
    );
    if (ok != true || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Subscription added'),
        backgroundColor: AppColors.success,
      ),
    );

    // If the new rule's first charge is due today, prompt to confirm/postpone
    // right away (reuses the same dashboard modal).
    ref.invalidate(pendingOccurrencesControllerProvider);
    await runConfirmationQueue(context);
  }

  Future<void> _openEdit(BuildContext context, RecurringExpense rule) async {
    final ok = await showEditSheet<bool>(
      context,
      (_) => EditRecurringExpenseSheet(existing: rule),
    );
    if (ok == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Subscription updated'),
          backgroundColor: AppColors.surfaceAlt,
        ),
      );
    }
  }

  Future<void> _toggleActive(WidgetRef ref, RecurringExpense rule) async {
    HapticFeedback.selectionClick();
    try {
      await ref
          .read(recurringExpensesRepositoryProvider)
          .update(id: rule.id, isActive: !rule.isActive);
      _invalidate(ref);
    } on RecurringExpensesApiException catch (_) {
      // swallow; surfaced as no-change on UI
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    RecurringExpense rule,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Remove subscription?', style: AppTextStyles.titleM),
        content: Text(
          'Future charges from "${rule.label}" will stop. Past transactions stay in your history.',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: AppTextStyles.labelStrong.copyWith(
                color: AppColors.inkMid,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Remove',
              style: AppTextStyles.labelStrong.copyWith(
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(recurringExpensesRepositoryProvider).remove(rule.id);
      _invalidate(ref);
      messenger.showSnackBar(
        const SnackBar(content: Text('Subscription removed')),
      );
    } on RecurringExpensesApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    }
  }

  void _invalidate(WidgetRef ref) {
    ref.invalidate(recurringExpensesControllerProvider);
    ref.invalidate(upcomingBillsControllerProvider);
    ref.invalidate(dashboardControllerProvider);
    ref.invalidate(transactionsControllerProvider);
    ref.invalidate(analyticsControllerProvider);
  }
}

/// Amber block: what the active rules cost a month, and which charge is next.
class _TotalBlock extends StatelessWidget {
  final List<RecurringExpense> rules;
  const _TotalBlock({required this.rules});

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.simpleCurrency(
      locale: 'en_US',
      decimalDigits: 0,
    );
    final active = rules.where((r) => r.isActive);
    RecurringExpense? next;
    DateTime? nextAt;
    for (final r in active) {
      final d = _nextDate(r);
      if (d != null && (nextAt == null || d.isBefore(nextAt))) {
        next = r;
        nextAt = d;
      }
    }
    final count = rules.activeCount;

    return ManageTotalBlock(
      color: AppColors.categories['subscriptions']!.color,
      label: 'Every month',
      value: '${money.format(rules.activeMonthlyTotal)}/mo',
      badge: '$count active',
      caption: next == null
          ? null
          : 'Next: ${next.label} on ${DateFormat('MMM d').format(nextAt!)}',
    );
  }
}

class _RuleCard extends StatelessWidget {
  final RecurringExpense rule;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _RuleCard({
    required this.rule,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.simpleCurrency(
      locale: 'en_US',
      decimalDigits: 2,
    );
    final color =
        AppColors.categories[rule.categoryKey]?.color ??
        AppColors.categories['subscriptions']!.color;
    final next = rule.isActive ? _nextDate(rule) : null;

    return ManageItemCard(
      icon: kCategoryIcons[rule.categoryKey] ?? Icons.autorenew_rounded,
      color: color,
      title: rule.label,
      subtitle: '${money.format(rule.amount)} · ${_cadenceLabel(rule)}',
      meta: next == null ? null : 'Next ${DateFormat('MMM d').format(next)}',
      active: rule.isActive,
      onTap: onEdit,
      onToggle: onToggle,
      onRemove: onDelete,
    );
  }
}

String _cadenceLabel(RecurringExpense rule) {
  switch (rule.frequency) {
    case RecurrenceFrequency.weekly:
      return 'every week';
    case RecurrenceFrequency.biweekly:
      return 'every 2 weeks';
    case RecurrenceFrequency.monthly:
      return 'every month';
    case RecurrenceFrequency.custom:
      final n = rule.intervalDays ?? 0;
      return 'every $n days';
  }
}

DateTime? _nextDate(RecurringExpense rule) {
  try {
    final now = DateTime.now();
    return nextOccurrence(rule, DateTime(now.year, now.month, now.day));
  } catch (_) {
    return null;
  }
}
