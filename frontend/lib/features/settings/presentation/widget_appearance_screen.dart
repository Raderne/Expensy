import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/category_avatar.dart';
import '../../../core/widgets/header_back_button.dart';
import '../../../core/widgets_home/home_widget_service.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../dashboard/domain/budget_pace.dart';
import '../../dashboard/domain/recent_transaction.dart';
import '../../goals/application/goals_controller.dart';
import '../../goals/domain/goal.dart';
import '../application/widget_appearance_controller.dart';
import '../domain/widget_appearance.dart';

/// One look per home-screen widget: Color, Dark or See-through. Each preview
/// uses the user's own figures, and a change goes to the home screen at once.
class WidgetAppearanceScreen extends ConsumerWidget {
  const WidgetAppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final looks = ref.watch(widgetAppearanceProvider);
    final inset = pageInsetOf(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(inset, 8, inset, 12),
              child: Row(
                children: [
                  HeaderBackButton.onSurface(onTap: () => context.pop()),
                  Expanded(
                    child: Text(
                      'Widgets',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleM.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  inset,
                  0,
                  inset,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  for (final type in WidgetType.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _WidgetCard(
                        type: type,
                        look: looks[type] ?? type.defaultLook,
                        onChanged: (look) => ref
                            .read(widgetAppearanceProvider.notifier)
                            .set(type, look),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                    child: Text(
                      'To add one, hold an empty spot on your home screen, tap Widgets and look for Expensy.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.muted.copyWith(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WidgetCard extends StatelessWidget {
  final WidgetType type;
  final WidgetLook look;
  final ValueChanged<WidgetLook> onChanged;

  const _WidgetCard({
    required this.type,
    required this.look,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    type.label,
                    style: AppTextStyles.titleS.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(type.sizes, style: AppTextStyles.muted),
              ],
            ),
          ),
          // A stand-in wallpaper, so See-through reads as see-through.
          ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.all(12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF6E93A3), Color(0xFF2C4350)],
                ),
              ),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.1,
                child: _Preview(type: type, look: look),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _LookPicker(
            widgetLabel: type.label,
            value: look,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _LookPicker extends StatelessWidget {
  final String widgetLabel;
  final WidgetLook value;
  final ValueChanged<WidgetLook> onChanged;

  const _LookPicker({
    required this.widgetLabel,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final look in WidgetLook.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: look == value,
                inMutuallyExclusiveGroup: true,
                label: '$widgetLabel, ${look.label}',
                excludeSemantics: true,
                child: Material(
                  color: look == value ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (look == value) return;
                      HapticFeedback.selectionClick();
                      onChanged(look);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Center(
                        child: Text(
                          look.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelStrong.copyWith(
                            color: look == value
                                ? AppColors.onAccent
                                : AppColors.inkMid,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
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

// ── Previews ─────────────────────────────────────────────────────────────────
//
// Flutter twins of the Kotlin-drawn widgets. Keep colors in step with
// android/…/WidgetPainter.kt and the providers.

/// Colors shared by the two dark looks.
Color _cardOf(WidgetLook look) => look == WidgetLook.glass
    ? AppColors.ground.withValues(alpha: 0.62)
    : AppColors.surface;

Color _softOf(WidgetLook look) =>
    look == WidgetLook.glass ? const Color(0xFFDEDDE6) : AppColors.inkLight;

final _usd = NumberFormat.simpleCurrency(locale: 'en_US', decimalDigits: 0);

class _Preview extends ConsumerWidget {
  final WidgetType type;
  final WidgetLook look;
  const _Preview({required this.type, required this.look});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (type) {
      case WidgetType.budget:
        final info = ref
            .watch(dashboardControllerProvider)
            .value
            ?.summary
            .budget;
        final now = DateTime.now();
        return _BudgetPreview(
          look: look,
          // Without a budget, show an example rather than an empty card.
          pace: info != null && info.isSet
              ? BudgetPace.of(info, now)
              : BudgetPace(
                  budget: 2000,
                  spent: 600,
                  daysInMonth: DateTime(now.year, now.month + 1, 0).day,
                  day: 15,
                ),
        );
      case WidgetType.quickAdd:
        return _AddPreview(look: look);
      case WidgetType.goal:
        final goals = ref.watch(goalsControllerProvider).value ?? const [];
        return _GoalPreview(
          look: look,
          goal:
              widgetGoal(goals) ??
              const Goal(
                id: '',
                name: 'Trip',
                icon: 'flight',
                color: '#2DD4BF',
                targetAmount: 3000,
                savedAmount: 1000,
              ),
        );
      case WidgetType.recent:
        final rows =
            ref.watch(dashboardControllerProvider).value?.recentTransactions ??
            const <RecentTransaction>[];
        return _LatestPreview(look: look, rows: rows.take(2).toList());
    }
  }
}

class _Block extends StatelessWidget {
  final Color color;
  final double? width;
  final double height;
  final Widget child;

  const _Block({
    required this.color,
    this.width,
    required this.height,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: child,
  );
}

class _Bar extends StatelessWidget {
  final double value;
  final Color fill;
  final Color track;
  const _Bar({required this.value, required this.fill, required this.track});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LinearProgressIndicator(
      value: value.clamp(0.0, 1.0),
      minHeight: 8,
      color: fill,
      backgroundColor: track,
    ),
  );
}

class _BudgetPreview extends StatelessWidget {
  final WidgetLook look;
  final BudgetPace pace;
  const _BudgetPreview({required this.look, required this.pace});

  @override
  Widget build(BuildContext context) {
    final tone = pace.isOver
        ? const Color(0xFFFF6B6B)
        : pace.onPace
        ? AppColors.primary
        : AppColors.categories['subscriptions']!.color;
    final colored = look == WidgetLook.color;
    final ink = colored ? AppColors.onFill(tone) : AppColors.ink;
    final soft = colored ? ink.withValues(alpha: 0.84) : _softOf(look);
    final tag = pace.isOver
        ? 'Over budget'
        : pace.onPace
        ? 'On pace'
        : 'Over pace';
    final pill = !pace.isOver && pace.onPace
        ? AppColors.accent
        : colored
        ? Colors.white
        : tone;
    final small = AppTextStyles.labelStrong.copyWith(
      color: soft,
      fontWeight: FontWeight.w600,
    );

    return _Block(
      color: colored ? tone : _cardOf(look),
      width: double.infinity,
      height: 146,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${pace.isOver ? 'Over' : 'Left'} for ${DateFormat.MMMM().format(DateTime.now())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: small,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: pill,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  tag,
                  style: AppTextStyles.labelStrong.copyWith(
                    color: AppColors.onBlock,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _usd.format(pace.left.abs()),
              style: AppTextStyles.moneyDisplay(size: 38, color: ink),
            ),
          ),
          _Bar(
            value: pace.spentFraction,
            fill: colored
                ? ink
                : pace.onPace
                ? AppColors.primaryInk
                : tone,
            track: colored
                ? AppColors.ground.withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.16),
          ),
          Text(
            '${_usd.format(pace.spent)} of ${_usd.format(pace.budget)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: small,
          ),
        ],
      ),
    );
  }
}

class _AddPreview extends StatelessWidget {
  final WidgetLook look;
  const _AddPreview({required this.look});

  @override
  Widget build(BuildContext context) {
    final colored = look == WidgetLook.color;
    return _Block(
      color: colored ? AppColors.accent : _cardOf(look),
      width: 146,
      height: 146,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colored ? AppColors.onAccent : AppColors.accent,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              Icons.add_rounded,
              size: 28,
              color: colored ? AppColors.accent : AppColors.onAccent,
            ),
          ),
          Text(
            'Add\nexpense',
            style: AppTextStyles.titleL.copyWith(
              color: colored ? AppColors.onAccent : AppColors.ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalPreview extends StatelessWidget {
  final WidgetLook look;
  final Goal goal;
  const _GoalPreview({required this.look, required this.goal});

  @override
  Widget build(BuildContext context) {
    final colored = look == WidgetLook.color;
    final ink = colored ? AppColors.onFill(goal.colorValue) : AppColors.ink;
    final accent = colored ? ink : AppColors.inkOn(goal.colorValue);
    return _Block(
      color: colored ? goal.colorValue : _cardOf(look),
      width: 146,
      height: 146,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(goal.iconData, size: 24, color: accent),
              const Spacer(),
              Text(
                '${goal.pct}%',
                style: AppTextStyles.moneyDisplay(size: 24, color: ink),
              ),
            ],
          ),
          const Spacer(),
          Text(
            goal.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleS.copyWith(
              color: ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          _Bar(
            value: goal.progress,
            fill: accent,
            track: ink.withValues(alpha: 0.18),
          ),
          const SizedBox(height: 6),
          Text(
            goalLeftLabel(goal),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelStrong.copyWith(
              color: colored ? ink.withValues(alpha: 0.88) : _softOf(look),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestPreview extends StatelessWidget {
  final WidgetLook look;
  final List<RecentTransaction> rows;
  const _LatestPreview({required this.look, required this.rows});

  @override
  Widget build(BuildContext context) {
    final colored = look == WidgetLook.color;
    final ink = colored ? Colors.white : AppColors.ink;
    final soft = colored ? Colors.white.withValues(alpha: 0.86) : _softOf(look);
    final money = NumberFormat.simpleCurrency(locale: 'en_US');
    return _Block(
      color: colored ? AppColors.primary : _cardOf(look),
      width: double.infinity,
      height: 146,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            rows.isEmpty ? 'Nothing here yet' : 'Latest',
            style: AppTextStyles.titleS.copyWith(
              color: ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (rows.isEmpty)
            Text(
              'Your latest expenses show up here.',
              style: AppTextStyles.body.copyWith(color: soft),
            ),
          for (final t in rows)
            Row(
              children: [
                CategoryAvatar(
                  categoryKey: t.category.key,
                  abbr: t.category.abbr,
                  color: t.category.colorValue,
                  bgTint: t.category.bgTintValue,
                  size: 34,
                  radius: 11,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    (t.note ?? '').trim().isEmpty
                        ? t.category.label
                        : t.note!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${t.amount >= 0 ? '+' : '−'}${money.format(t.amount.abs())}',
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: t.amount < 0
                        ? ink
                        : colored
                        ? AppColors.accent
                        : AppColors.success,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
