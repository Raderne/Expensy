import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/categories_repository.dart';
import '../../../../core/layout/breakpoints.dart';
import '../../../../core/models/category.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hero_gradient.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../application/month_nav_direction.dart';
import '../../application/transactions_controller.dart';
import 'filters_sheet.dart';
import 'month_nav.dart';

/// "Activity" title, month summary, filters, month navigator and the
/// category chip row.
///
/// Used as the compact screen's fixed hero *and* as the expanded shell's
/// full-width destination header. Because it is the one place the month is
/// stated, the panes underneath carry no month control of their own — that
/// duplication is exactly what made the unfolded layout read as two apps.
class TransactionsHeaderBar extends ConsumerWidget {
  const TransactionsHeaderBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final async = ref.watch(transactionsViewProvider);
    final state = async.value;

    return DecoratedBox(
      decoration: HeroGradient.decoration,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          pageInsetOf(context),
          topInset + 10,
          pageInsetOf(context),
          14,
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Expanded rather than Spacer: in a narrow window or at a large
                // system font the title must give way to the filter button, not
                // push it off the edge.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Activity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleL.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                      if (state != null)
                        Text(
                          _summary(state),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.muted.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkLight,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (state != null)
                  _FilterButton(
                    active: state.filters.isActive,
                    onTap: () => showTransactionsFiltersSheet(
                      context,
                      initial: state.filters,
                      onApply: (filters) => ref
                          .read(transactionsControllerProvider.notifier)
                          .applyFilters(filters),
                    ),
                  )
                else
                  const ShimmerBox(height: 44, width: 44, radius: 14),
              ],
            ),
            const SizedBox(height: 12),
            if (state != null)
              MonthNav(
                month: state.month,
                canGoPrev: !state.isAtOldest,
                canGoNext: !state.isAtNewest,
                onPrev: () => _navigate(ref, older: true),
                onNext: () => _navigate(ref, older: false),
                onHero: true,
              )
            else
              const SizedBox(
                height: 40,
                child: Center(
                  child: ShimmerBox(height: 22, width: 148, radius: 6),
                ),
              ),
            if (state != null) ...[
              const SizedBox(height: 12),
              _CategoryChips(
                selectedId: state.filters.categoryId,
                onSelect: (id) {
                  HapticFeedback.selectionClick();
                  ref
                      .read(transactionsControllerProvider.notifier)
                      .applyFilters(
                        state.filters.copyWith(
                          categoryId: id,
                          clearCategoryId: id == null,
                        ),
                      );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _summary(TransactionsState s) {
    final money = NumberFormat.simpleCurrency(locale: 'en_US');
    final spent = '$kMinus${money.format(s.expenses.abs())} spent';
    return s.income > 0 ? '$spent · +${money.format(s.income)} in' : spent;
  }

  /// Records the direction (for the body's slide transition), fires a light
  /// haptic, then triggers the month change.
  void _navigate(WidgetRef ref, {required bool older}) {
    final dir = ref.read(monthNavDirectionProvider.notifier);
    older ? dir.older() : dir.newer();
    HapticFeedback.selectionClick();
    final controller = ref.read(transactionsControllerProvider.notifier);
    older ? controller.previousMonth() : controller.nextMonth();
  }
}

class _FilterButton extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;

  const _FilterButton({required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: active ? 'Filters, active' : 'Filters',
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              children: [
                Center(
                  child: CustomPaint(
                    size: const Size(16, 13),
                    painter: _FilterIconPainter(),
                  ),
                ),
                if (active)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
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

class _FilterIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.ink;
    void bar(double x, double y, double w) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, 1.8),
          const Radius.circular(0.9),
        ),
        paint,
      );
    }

    bar(0, 0, 16);
    bar(3, 5.5, 10);
    bar(6, 11, 4);
  }

  @override
  bool shouldRepaint(covariant _FilterIconPainter oldDelegate) => false;
}

/// One-tap category filter: "All" plus every category, scrolling sideways.
/// The selected chip is the lime block; the rest are dark with a color dot.
class _CategoryChips extends ConsumerWidget {
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  const _CategoryChips({required this.selectedId, required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesViewProvider).value ?? const <Category>[];
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        // Bleed to the screen edges so chips scroll off-screen, not into a wall.
        clipBehavior: Clip.none,
        children: [
          _Chip(
            label: 'All',
            selected: selectedId == null,
            onTap: () => onSelect(null),
          ),
          for (final c in cats) ...[
            const SizedBox(width: 8),
            _Chip(
              label: c.label,
              dot: c.colorValue,
              selected: c.id == selectedId,
              onTap: () => onSelect(c.id == selectedId ? null : c.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color? dot;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dot,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onAccent : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Filter: $label',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.accent : AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dot != null) ...[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: dot,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: AppTextStyles.labelStrong.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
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
