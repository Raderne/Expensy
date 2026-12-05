import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/header_back_button.dart';
import '../../../core/widgets/money_text.dart';
import '../../profile/presentation/widgets/edit_sheet_shell.dart';
import '../application/goals_controller.dart';
import '../data/goals_repository.dart';
import '../domain/goal.dart';
import 'widgets/add_funds_sheet.dart';
import 'widgets/edit_goal_sheet.dart';
import 'widgets/goal_estimate_sheet.dart';
import 'widgets/rollover_prompt.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsControllerProvider);
    final goals = goalsAsync.value ?? const <Goal>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _Header(onAdd: () => _openAdd(context))),
            if (goals.isNotEmpty)
              SliverToBoxAdapter(child: _TotalBlock(goals: goals)),
            const SliverToBoxAdapter(child: RolloverPrompt()),
            goalsAsync.when(
              loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              ),
              error: (_, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: _ErrorState(
                  onRetry: () =>
                      ref.read(goalsControllerProvider.notifier).refresh(),
                ),
              ),
              data: (list) => SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  pageInsetOf(context),
                  12,
                  pageInsetOf(context),
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList.list(
                  children: [
                    if (list.isEmpty)
                      const _EmptyState()
                    else
                      ...list.map(
                        (g) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _GoalBlock(
                            goal: g,
                            onEdit: () => _openEdit(context, g),
                            onDelete: () => _confirmDelete(context, ref, g),
                            onAddFunds: () => _openAddFunds(context, g),
                            onEstimate: () => _openEstimate(context, g),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    _AddGoalButton(onTap: () => _openAdd(context)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAdd(BuildContext context) async {
    final ok = await showEditSheet<bool>(context, (_) => const EditGoalSheet());
    if (ok == true && context.mounted) _toast(context, 'Goal created');
  }

  Future<void> _openEdit(BuildContext context, Goal goal) async {
    final ok = await showEditSheet<bool>(
      context,
      (_) => EditGoalSheet(existing: goal),
    );
    if (ok == true && context.mounted) _toast(context, 'Goal updated');
  }

  Future<void> _openAddFunds(BuildContext context, Goal goal) async {
    final ok = await showEditSheet<bool>(
      context,
      (_) => AddFundsSheet(goal: goal),
    );
    if (ok == true && context.mounted) _toast(context, 'Funds added');
  }

  Future<void> _openEstimate(BuildContext context, Goal goal) async {
    await GoalEstimateSheet.show(context, goal);
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Goal goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Delete goal?', style: AppTextStyles.titleM),
        content: Text(
          'This removes "${goal.name}" and its saved progress. This can’t be undone.',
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
              'Delete',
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
      await ref.read(goalsRepositoryProvider).delete(goal.id);
      ref.invalidate(goalsControllerProvider);
      if (context.mounted) _toast(context, 'Goal deleted');
    } on GoalsApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.surfaceAlt),
    );
  }
}

// ─── Header ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onAdd;
  const _Header({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final inset = pageInsetOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 8, inset, 12),
      child: Row(
        children: [
          HeaderBackButton.onSurface(onTap: () => context.pop()),
          Expanded(
            child: Text(
              'Goals',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleM.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'New goal',
            excludeSemantics: true,
            child: Material(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onAdd,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.add_rounded,
                    size: 24,
                    color: AppColors.onAccent,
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

// ─── Total block ─────────────────────────────────────────────────────────────

/// The violet block: total saved, against the total of all targets, with a bar
/// split by goal so each goal's share of the savings is visible.
class _TotalBlock extends StatelessWidget {
  final List<Goal> goals;
  const _TotalBlock({required this.goals});

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.simpleCurrency(
      locale: 'en_US',
      decimalDigits: 0,
    );
    final target = goals.totalTarget;
    final monthly = goals.monthlySavings;
    final count = goals.length;
    final fg = Colors.white.withValues(alpha: 0.92);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pageInsetOf(context)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SAVED SO FAR',
              style: AppTextStyles.mutedSmall.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MoneyText(
                goals.totalSaved,
                style: AppTextStyles.moneyDisplay(size: 44),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'of ${money.format(target)} across $count ${count == 1 ? 'goal' : 'goals'}',
              style: AppTextStyles.label.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (target > 0) ...[
              const SizedBox(height: 12),
              _SplitBar(goals: goals, target: target),
            ],
            if (monthly > 0) ...[
              const SizedBox(height: 10),
              Text(
                '${money.format(monthly)}/mo keeps your dated goals on track',
                style: AppTextStyles.label.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One bar over the sum of all targets: a segment per goal for what it has
/// saved, the rest left as track.
class _SplitBar extends StatelessWidget {
  final List<Goal> goals;
  final double target;
  const _SplitBar({required this.goals, required this.target});

  @override
  Widget build(BuildContext context) {
    final saved = goals.totalSaved;
    return Semantics(
      label: '${(saved / target * 100).round()} percent of all targets saved',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 12,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final g in goals)
                if (g.savedAmount > 0)
                  Expanded(
                    flex: (g.savedAmount.clamp(0, target) / target * 1000)
                        .round()
                        .clamp(1, 1000),
                    child: Container(
                      margin: const EdgeInsets.only(right: 2),
                      color: g.colorValue,
                    ),
                  ),
              if (saved < target)
                Expanded(
                  flex: ((target - saved) / target * 1000).round().clamp(
                    1,
                    1000,
                  ),
                  child: ColoredBox(
                    color: AppColors.onBlock.withValues(alpha: 0.28),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Goal block ──────────────────────────────────────────────────────────────

/// A goal as a solid block in its own color. Add funds is the main action;
/// Estimate sits beside it; edit and delete live in the ⋯ menu.
class _GoalBlock extends StatelessWidget {
  final Goal goal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddFunds;
  final VoidCallback onEstimate;

  const _GoalBlock({
    required this.goal,
    required this.onEdit,
    required this.onDelete,
    required this.onAddFunds,
    required this.onEstimate,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.simpleCurrency(
      locale: 'en_US',
      decimalDigits: 0,
    );
    final color = goal.colorValue;
    final fg = AppColors.onFill(color);
    final soft = fg.withValues(alpha: 0.8);
    final chip = AppColors.onBlock.withValues(
      alpha: AppColors.isLightHue(color) ? 0.12 : 0.22,
    );
    final monthly = goal.monthlyContribution;

    final String sub;
    if (goal.isComplete) {
      sub = 'Goal reached';
    } else if (goal.targetDate != null) {
      sub = 'Target ${DateFormat('MMM yyyy').format(goal.targetDate!)}';
    } else {
      sub = 'No target date';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: chip,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(goal.iconData, color: fg, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleS.copyWith(
                        color: fg,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      sub,
                      style: AppTextStyles.label.copyWith(
                        color: soft,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${goal.pct}%',
                style: AppTextStyles.moneyDisplay(size: 30, color: fg),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: '${goal.pct} percent saved',
            excludeSemantics: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: goal.progress.clamp(0.0, 1.0),
                minHeight: 8,
                color: fg,
                backgroundColor: AppColors.onBlock.withValues(alpha: 0.2),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${money.format(goal.savedAmount)} of ${money.format(goal.targetAmount)}',
                  style: AppTextStyles.labelStrong.copyWith(
                    color: fg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (monthly > 0 && !goal.isComplete)
                Text(
                  '${money.format(monthly)}/mo to stay on track',
                  style: AppTextStyles.label.copyWith(
                    color: soft,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BlockButton(
                  icon: Icons.add_rounded,
                  label: 'Add funds',
                  background: AppColors.onBlock,
                  foreground: Colors.white,
                  onTap: onAddFunds,
                ),
              ),
              const SizedBox(width: 8),
              _BlockButton(
                icon: Icons.auto_awesome_rounded,
                label: 'Estimate',
                background: chip,
                foreground: fg,
                onTap: onEstimate,
              ),
              const SizedBox(width: 8),
              _GoalMenu(
                goalName: goal.name,
                background: chip,
                foreground: fg,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BlockButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _BlockButton({
    required this.icon,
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
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: foreground),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTextStyles.labelStrong.copyWith(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _GoalAction { edit, delete }

/// Edit and delete, kept off the front of the block.
class _GoalMenu extends StatelessWidget {
  final String goalName;
  final Color background;
  final Color foreground;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _GoalMenu({
    required this.goalName,
    required this.background,
    required this.foreground,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: PopupMenuButton<_GoalAction>(
        tooltip: 'More options for $goalName',
        color: AppColors.surfaceAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onSelected: (a) => a == _GoalAction.edit ? onEdit() : onDelete(),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: _GoalAction.edit,
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 20, color: AppColors.ink),
                const SizedBox(width: 12),
                Text('Edit goal', style: AppTextStyles.bodyStrong),
              ],
            ),
          ),
          PopupMenuItem(
            value: _GoalAction.delete,
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.dangerInk,
                ),
                const SizedBox(width: 12),
                Text(
                  'Delete goal',
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.dangerInk,
                  ),
                ),
              ],
            ),
          ),
        ],
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.more_horiz_rounded, color: foreground),
        ),
      ),
    );
  }
}

// ─── Add tile / states ───────────────────────────────────────────────────────

class _AddGoalButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddGoalButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.inkFaint, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded, size: 20, color: AppColors.accent),
              const SizedBox(width: 6),
              Text(
                'New goal',
                style: AppTextStyles.labelStrong.copyWith(
                  color: AppColors.accent,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 24, 8, 16),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.savings_rounded,
              color: AppColors.onAccent,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text('No goals yet', style: AppTextStyles.titleS),
          const SizedBox(height: 4),
          Text(
            'Create a savings goal and track your progress toward it.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.inkLight),
            const SizedBox(height: 12),
            Text('Could not load goals', style: AppTextStyles.bodyStrong),
            const SizedBox(height: 4),
            Text(
              'Check your connection and try again.',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Retry',
                style: AppTextStyles.labelStrong.copyWith(
                  color: AppColors.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
