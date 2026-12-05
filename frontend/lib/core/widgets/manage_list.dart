import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../layout/breakpoints.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'header_back_button.dart';

/// Building blocks for the "manage a list of rules" screens (recurring
/// expenses, income sources): header with a lime add button, a solid total
/// block, item cards with a ⋯ menu, and a dashed add tile. Same language as
/// the Goals screen.

class ManageHeader extends StatelessWidget {
  final String title;
  final String addLabel;
  final VoidCallback onAdd;

  const ManageHeader({
    super.key,
    required this.title,
    required this.addLabel,
    required this.onAdd,
  });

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
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleM.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: addLabel,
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

/// A solid color block with a small label, a big figure and a caption.
class ManageTotalBlock extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  final String? caption;
  final String? badge;

  const ManageTotalBlock({
    super.key,
    required this.color,
    required this.label,
    required this.value,
    this.caption,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final fg = AppColors.onFill(color);
    final soft = fg.withValues(alpha: 0.85);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pageInsetOf(context)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    style: AppTextStyles.mutedSmall.copyWith(
                      color: soft,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.onBlock.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge!,
                      style: AppTextStyles.labelStrong.copyWith(
                        color: fg,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTextStyles.moneyDisplay(size: 44, color: fg),
              ),
            ),
            if (caption != null) ...[
              const SizedBox(height: 6),
              Text(
                caption!,
                style: AppTextStyles.label.copyWith(
                  color: soft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _ItemAction { toggle, remove }

/// A rule as a flat card: solid icon tile, title, detail lines, and a ⋯ menu
/// holding pause/resume and remove. Tapping the card edits it. A paused rule
/// is dimmed and tagged.
class ManageItemCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String? meta;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  const ManageItemCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.onTap,
    required this.onToggle,
    required this.onRemove,
    this.meta,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(22);
    return Opacity(
      opacity: active ? 1 : 0.6,
      child: Material(
        color: AppColors.surface,
        borderRadius: br,
        child: InkWell(
          borderRadius: br,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: AppColors.onFill(color), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyStrong.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!active) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Paused',
                                style: AppTextStyles.mutedSmall.copyWith(
                                  color: AppColors.inkMid,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTextStyles.muted.copyWith(fontSize: 13),
                      ),
                      if (meta != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          meta!,
                          style: AppTextStyles.mutedSmall.copyWith(
                            color: AppColors.inkMid,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<_ItemAction>(
                  tooltip: 'More options for $title',
                  color: AppColors.surfaceAlt,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  icon: Icon(Icons.more_horiz_rounded, color: AppColors.inkMid),
                  onSelected: (a) =>
                      a == _ItemAction.toggle ? onToggle() : onRemove(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _ItemAction.toggle,
                      child: Row(
                        children: [
                          Icon(
                            active
                                ? Icons.pause_circle_outline
                                : Icons.play_circle_outline,
                            size: 20,
                            color: AppColors.ink,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            active ? 'Pause' : 'Resume',
                            style: AppTextStyles.bodyStrong,
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _ItemAction.remove,
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: AppColors.dangerInk,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Remove',
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: AppColors.dangerInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dashed full-width "add" tile at the end of a list.
class ManageAddTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const ManageAddTile({super.key, required this.label, required this.onTap});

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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded, size: 20, color: AppColors.accent),
              const SizedBox(width: 6),
              Text(
                label,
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

/// Icon, title and one line, for a list with nothing in it yet.
class ManageEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const ManageEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 20),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: AppColors.onAccent, size: 30),
          ),
          const SizedBox(height: 14),
          Text(title, style: AppTextStyles.titleS),
          const SizedBox(height: 4),
          Text(body, textAlign: TextAlign.center, style: AppTextStyles.body),
        ],
      ),
    );
  }
}
