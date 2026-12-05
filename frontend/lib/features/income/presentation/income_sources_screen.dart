import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/manage_list.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../profile/presentation/widgets/edit_sheet_shell.dart';
import '../../recurring_confirmations/application/pending_occurrences_controller.dart';
import '../../recurring_confirmations/presentation/confirmation_queue.dart';
import '../../transactions/application/transactions_controller.dart';
import '../application/income_controller.dart';
import '../data/income_repository.dart';
import '../domain/recurring_income.dart';
import 'widgets/edit_recurring_income_sheet.dart';

class IncomeSourcesScreen extends ConsumerWidget {
  const IncomeSourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeAsync = ref.watch(incomeControllerProvider);
    final sources = incomeAsync.value ?? const <RecurringIncome>[];
    final money = NumberFormat.simpleCurrency(
      locale: 'en_US',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ManageHeader(
                title: 'Income sources',
                addLabel: 'Add income source',
                onAdd: () => _openAdd(context, ref),
              ),
            ),
            if (sources.isNotEmpty)
              SliverToBoxAdapter(
                child: ManageTotalBlock(
                  color: AppColors.categories['travel']!.color,
                  label: 'Monthly income',
                  value: '${money.format(sources.activeMonthlyTotal)}/mo',
                  badge:
                      '${sources.activeCount} ${sources.activeCount == 1 ? 'source' : 'sources'}',
                  caption:
                      'On payday we’ll ask you to confirm the income or postpone it.',
                ),
              ),
            incomeAsync.when(
              loading: () => const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              ),
              error: (e, _) => SliverFillRemaining(
                child: Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(incomeControllerProvider),
                    child: const Text('Retry'),
                  ),
                ),
              ),
              data: (sources) => SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  pageInsetOf(context),
                  12,
                  pageInsetOf(context),
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList.list(
                  children: [
                    if (sources.isEmpty)
                      const ManageEmptyState(
                        icon: Icons.payments_outlined,
                        title: 'No income sources yet',
                        body:
                            'Add your salary or other regular pay. On payday we’ll ask you to confirm it.',
                      )
                    else
                      ...sources.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ManageItemCard(
                            icon: Icons.payments_outlined,
                            color: AppColors.categories['travel']!.color,
                            title: s.label,
                            subtitle: '${money.format(s.amount)}/mo',
                            meta: 'Paid on day ${s.dayOfMonth}',
                            active: s.isActive,
                            onTap: () => _openEdit(context, s),
                            onToggle: () => _toggleActive(ref, s),
                            onRemove: () => _confirmDelete(context, ref, s),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    ManageAddTile(
                      label: 'Add income source',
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
      (_) => const EditRecurringIncomeSheet(),
    );
    if (ok != true || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Income source added'),
        backgroundColor: AppColors.success,
      ),
    );

    // If the new source's payday is today, prompt to confirm/postpone right away
    // (reuses the same dashboard modal).
    ref.invalidate(pendingOccurrencesControllerProvider);
    await runConfirmationQueue(context);
  }

  Future<void> _openEdit(BuildContext context, RecurringIncome source) async {
    final ok = await showEditSheet<bool>(
      context,
      (_) => EditRecurringIncomeSheet(existing: source),
    );
    if (ok == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Income source updated'),
          backgroundColor: AppColors.surfaceAlt,
        ),
      );
    }
  }

  Future<void> _toggleActive(WidgetRef ref, RecurringIncome source) async {
    try {
      await ref
          .read(incomeRepositoryProvider)
          .updateRecurring(id: source.id, isActive: !source.isActive);
      ref.invalidate(incomeControllerProvider);
      ref.invalidate(dashboardControllerProvider);
      ref.invalidate(transactionsControllerProvider);
    } on IncomeApiException catch (e) {
      // ignore: use_build_context_synchronously — no context here
      debugPrint(e.message);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    RecurringIncome source,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Remove source?', style: AppTextStyles.titleM),
        content: Text(
          'Future automatic posts from "${source.label}" will stop. Past income stays in your history.',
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
      await ref.read(incomeRepositoryProvider).deleteRecurring(source.id);
      ref.invalidate(incomeControllerProvider);
      ref.invalidate(dashboardControllerProvider);
      ref.invalidate(transactionsControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Income source removed')));
      }
    } on IncomeApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
      }
    }
  }
}
