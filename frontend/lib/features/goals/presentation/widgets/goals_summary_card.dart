import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/goals_controller.dart';
import '../../domain/goal.dart';

/// Savings goals on the dashboard as a row of color blocks, no header.
///
/// - 1 goal: one wide block.
/// - 2 goals: wide block + narrow block (the goal furthest from done is wide).
/// - 3+ goals: three equal blocks — two goals and a "view more" block.
///
/// Every block taps through to the Goals screen. Renders nothing until the
/// user has a goal.
class GoalsSummaryCard extends ConsumerWidget {
  const GoalsSummaryCard({super.key});

  static const double _height = 124;
  static const double _gap = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsControllerProvider).value ?? const <Goal>[];
    if (goals.isEmpty) return const SizedBox.shrink();

    // Goals furthest from done first — they need the most attention.
    final sorted = [...goals]..sort((a, b) => a.progress.compareTo(b.progress));

    final List<Widget> blocks;
    if (sorted.length > 2) {
      blocks = [
        Expanded(child: _GoalBlock(goal: sorted[0])),
        const SizedBox(width: _gap),
        Expanded(child: _GoalBlock(goal: sorted[1])),
        const SizedBox(width: _gap),
        Expanded(child: _MoreBlock(extra: sorted.length - 2)),
      ];
    } else {
      blocks = [
        Expanded(flex: 2, child: _GoalBlock(goal: sorted[0], wide: true)),
        if (sorted.length == 2) ...[
          const SizedBox(width: _gap),
          Expanded(child: _GoalBlock(goal: sorted[1])),
        ],
      ];
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        height: _height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: blocks,
        ),
      ),
    );
  }
}

/// Tappable rounded block that opens the Goals screen.
class _Block extends StatelessWidget {
  final Color color;
  final String semanticLabel;
  final Widget child;

  const _Block({
    required this.color,
    required this.semanticLabel,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(24);
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: color,
        borderRadius: br,
        child: InkWell(
          borderRadius: br,
          onTap: () => context.push('/profile/goals'),
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    );
  }
}

class _GoalBlock extends StatelessWidget {
  final Goal goal;
  final bool wide;
  const _GoalBlock({required this.goal, this.wide = false});

  @override
  Widget build(BuildContext context) {
    final color = goal.colorValue;
    final fg = AppColors.onFill(color);
    final pct = Text(
      '${goal.pct}%',
      maxLines: 1,
      style: AppTextStyles.moneyDisplay(size: wide ? 28 : 22, color: fg),
    );
    final name = Text(
      goal.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.titleS.copyWith(
        color: fg,
        fontSize: wide ? 15 : 13,
        fontWeight: FontWeight.w800,
      ),
    );

    return _Block(
      color: color,
      semanticLabel: '${goal.name}, ${goal.pct} percent saved',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(goal.iconData, size: 22, color: fg),
              if (wide) ...[const Spacer(), pct],
            ],
          ),
          if (wide)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name,
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: goal.progress.clamp(0.0, 1.0),
                    minHeight: 6,
                    color: fg,
                    backgroundColor: fg.withValues(alpha: 0.15),
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: pct),
                name,
              ],
            ),
        ],
      ),
    );
  }
}

class _MoreBlock extends StatelessWidget {
  final int extra;
  const _MoreBlock({required this.extra});

  @override
  Widget build(BuildContext context) {
    return _Block(
      color: AppColors.surface,
      semanticLabel: 'View all goals, $extra more',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Icon(
            Icons.arrow_forward_rounded,
            size: 22,
            color: AppColors.accent,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '+$extra',
                style: AppTextStyles.moneyDisplay(
                  size: 22,
                  color: AppColors.ink,
                ),
              ),
              Text(
                'View more',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleS.copyWith(
                  fontSize: 13,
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
