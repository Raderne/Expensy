import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/data/categories_repository.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/models/category.dart';
import '../../../core/layout/expanded_add_pane.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/system_overlays.dart';
import '../../../core/widgets/money_text.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../dashboard/domain/budget_pace.dart';
import '../../dashboard/domain/recent_transaction.dart';
import '../application/add_expense_controller.dart';
import '../domain/amount_input.dart';
import 'widgets/amount_display.dart';
import 'widgets/category_grid.dart';
import 'widgets/split_sheet.dart';
import 'widgets/success_popup.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  /// When true, renders as a shell companion pane (no route pop on close).
  final bool embedded;

  /// Called when the user dismisses the embedded pane. Ignored when not
  /// [embedded].
  final VoidCallback? onClose;

  const AddExpenseScreen({super.key, this.embedded = false, this.onClose});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  // Guards against opening the success popup more than once per save.
  bool _popupOpen = false;
  bool _redirectScheduled = false;

  Future<void> _onSaved(RecentTransaction tx) async {
    if (_popupOpen) return;
    _popupOpen = true;
    // Medium-impact haptic exactly once on save success.
    HapticFeedback.mediumImpact();

    final action = await showSuccessPopup(context, transaction: tx);
    _popupOpen = false;
    if (!mounted) return;

    // Clear the form either way; if the user didn't pick "Add Another",
    // close the modal / embedded pane back to wherever it was launched from.
    ref.read(addExpenseControllerProvider.notifier).reset();
    if (action != SuccessAction.addAnother) {
      _dismiss();
    }
  }

  void _dismiss() {
    if (widget.embedded) {
      widget.onClose?.call();
      return;
    }
    if (context.canPop()) context.pop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Fold/unfold or widget deep-link on an expanded window: don't cover the
    // two-pane shell with the fullscreen modal — hand off to the companion pane.
    if (widget.embedded || _redirectScheduled) return;
    if (!useTwoPane(context)) return;
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(expandedAddPaneProvider.notifier).open();
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addExpenseControllerProvider);
    final controller = ref.read(addExpenseControllerProvider.notifier);
    final categoriesAsync = ref.watch(categoriesViewProvider);

    ref.listen<AddExpenseState>(addExpenseControllerProvider, (prev, next) {
      if (prev?.saved == null && next.saved != null) {
        _onSaved(next.saved!);
      }
    });

    final amount = AmountInput.parse(state.amount);
    Category? selectedCategory;
    for (final c in categoriesAsync.value ?? const <Category>[]) {
      if (c.id == state.categoryId) {
        selectedCategory = c;
        break;
      }
    }

    final categorySection = categoriesAsync.when(
      loading: () => const _CategorySkeleton(),
      error: (e, _) =>
          _CategoryError(onRetry: () => ref.invalidate(categoriesProvider)),
      data: (cats) => CategoryGrid(
        categories: cats
            .where((c) => c.key != 'income' && c.key != 'subscriptions')
            .toList(),
        selectedId: state.categoryId,
        onSelect: controller.selectCategory,
      ),
    );

    // What this expense does to the month, when a budget is set.
    String? impact;
    final budget = ref.watch(dashboardViewProvider).value?.summary.budget;
    if (budget != null && budget.isSet) {
      final pace = BudgetPace.of(budget, DateTime.now());
      final left = pace.left - amount;
      final money = NumberFormat.simpleCurrency(locale: 'en_US');
      if (left < 0) {
        impact = 'This puts you ${money.format(-left)} over budget';
      } else if (amount > 0) {
        final days = pace.daysAfterToday + 1; // today still counts
        final perDay = formatMoney(
          math.max(0, left - pace.billsDue) / days,
          decimalDigits: 0,
        );
        impact = pace.billsDue > 0
            ? 'Leaves ${money.format(left)} · $perDay a day after bills'
            : 'Leaves ${money.format(left)} · about $perDay a day';
      } else {
        impact = '${money.format(left)} left this month';
      }
    }

    final header = _Header(
      onBack: _dismiss,
      splitEnabled: amount > 0,
      hasSplits: state.splits.isNotEmpty,
      onSplit: () => showSplitSheet(
        context,
        amount: amount,
        initial: state.splits,
        onChanged: controller.setSplits,
      ),
    );

    final saveButton = _SaveButton(
      label: amount <= 0
          ? 'Enter an amount'
          : state.categoryId == null
          ? 'Pick a category'
          : 'Save ${formatMoney(amount)}',
      enabled: state.canSave,
      saving: state.saving,
      error: state.error,
      onTap: controller.save,
    );

    final form = _FormLayout(
      header: header,
      amountDisplay: AmountDisplay(
        value: state.amount,
        category: selectedCategory,
        impact: impact,
        onChanged: controller.setAmount,
      ),
      categorySection: categorySection,
      note: _NoteField(onChanged: controller.setNote),
      saveButton: saveButton,
    );

    if (widget.embedded) {
      return ColoredBox(color: AppColors.background, child: form);
    }

    // The Scaffold shrinks the body above the phone keyboard, which is what
    // keeps Save pinned right on top of it.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemOverlays.background(context),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: form),
      ),
    );
  }
}

/// Header, then the scrolling form (amount, categories, note), then Save pinned
/// at the bottom — above the phone keyboard while it is open. Shared by the
/// fullscreen modal and the shell's companion pane.
class _FormLayout extends StatelessWidget {
  final Widget header;
  final Widget amountDisplay;
  final Widget categorySection;
  final Widget note;
  final Widget saveButton;

  const _FormLayout({
    required this.header,
    required this.amountDisplay,
    required this.categorySection,
    required this.note,
    required this.saveButton,
  });

  @override
  Widget build(BuildContext context) {
    final inset = pageInsetOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 4),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                amountDisplay,
                const SizedBox(height: 14),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionLabel(text: 'CATEGORY'),
                      categorySection,
                      const SizedBox(height: 12),
                      const _SectionLabel(text: 'NOTE'),
                      note,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 8, inset, 12),
          child: saveButton,
        ),
      ],
    );
  }
}

// ─── Header ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onBack;
  final bool splitEnabled;
  final bool hasSplits;
  final VoidCallback onSplit;

  const _Header({
    required this.onBack,
    required this.splitEnabled,
    required this.hasSplits,
    required this.onSplit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        pageInsetOf(context),
        2,
        pageInsetOf(context),
        10,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Close',
            excludeSemantics: true,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onBack,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.close_rounded,
                    size: 22,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Expanded so the title gives way (ellipsis) before the Split chip
          // overflows in narrow panes or at large text sizes.
          Expanded(
            child: Text(
              'New expense',
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleM.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _SplitButton(
            enabled: splitEnabled,
            active: hasSplits,
            onTap: onSplit,
          ),
        ],
      ),
    );
  }
}

/// Header action that opens the split sheet. Disabled (greyed, non-tappable)
/// until the user has entered a positive amount; shows an accent dot once at
/// least one split share exists.
class _SplitButton extends StatelessWidget {
  final bool enabled;
  final bool active;
  final VoidCallback onTap;

  const _SplitButton({
    required this.enabled,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Before an amount is entered the chip stays readable (inkLight on an
    // outlined surface) rather than fading to near-invisible, so people can
    // see that splitting exists.
    final fg = enabled ? AppColors.ink : AppColors.inkLight;
    return Semantics(
      button: true,
      enabled: enabled,
      label: active ? 'Split expense, active' : 'Split expense',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(
            color: enabled ? AppColors.inkFaint : AppColors.border,
            width: 1.2,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.call_split_rounded, size: 18, color: fg),
                const SizedBox(width: 6),
                Text(
                  'Split',
                  style: AppTextStyles.labelStrong.copyWith(color: fg),
                ),
                if (enabled && active) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Section label (CATEGORY / NOTE) ─────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTextStyles.muted.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

// ─── Note input ──────────────────────────────────────────────────────────────

class _NoteField extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _NoteField({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      maxLength: 140,
      maxLines: 1,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      style: AppTextStyles.bodyStrong.copyWith(fontSize: 15),
      decoration: InputDecoration(
        counterText: '',
        hintText: 'What was this for?',
        hintStyle: AppTextStyles.body.copyWith(
          color: AppColors.inkLight,
          fontSize: 15,
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
      ),
    );
  }
}

// ─── Save button ─────────────────────────────────────────────────────────────

class _SaveButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final bool saving;
  final String? error;
  final VoidCallback onTap;

  const _SaveButton({
    required this.label,
    required this.enabled,
    required this.saving,
    required this.error,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) ...[
          Text(
            error!,
            style: AppTextStyles.label.copyWith(color: AppColors.danger),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
        ],
        Semantics(
          key: const Key('add-expense-save'),
          button: true,
          enabled: enabled,
          child: GestureDetector(
            onTap: enabled ? onTap : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 58,
              decoration: BoxDecoration(
                color: enabled ? AppColors.accent : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.onAccent),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (enabled) ...[
                          const Icon(
                            Icons.check_rounded,
                            size: 20,
                            color: AppColors.onAccent,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: AppTextStyles.labelStrong.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: enabled
                                ? AppColors.onAccent
                                : AppColors.inkLight,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Category states ─────────────────────────────────────────────────────────

class _CategorySkeleton extends StatelessWidget {
  const _CategorySkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, _) => Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.inkFaint,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

class _CategoryError extends StatelessWidget {
  final VoidCallback onRetry;
  const _CategoryError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text('Could not load categories', style: AppTextStyles.bodyStrong),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppTextStyles.labelStrong.copyWith(
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
