import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Glyphs for the system categories, by key. Custom categories have no entry
/// and keep their letter badge until they get an icon of their own.
const Map<String, IconData> kCategoryIcons = {
  'food': Icons.restaurant_rounded,
  'travel': Icons.commute_rounded,
  'shop': Icons.shopping_bag_rounded,
  'health': Icons.favorite_rounded,
  'fun': Icons.local_activity_rounded,
  'home': Icons.home_rounded,
  'subscriptions': Icons.autorenew_rounded,
  'income': Icons.south_west_rounded,
};

/// Square category marker used in transaction rows and pickers.
///
/// System categories render as a solid tile in the category color with a
/// white (or, on light hues like amber, deep-ink) icon. Custom categories fall
/// back to the pale tint with their two-letter abbreviation.
class CategoryAvatar extends StatelessWidget {
  final String categoryKey;
  final String abbr;
  final Color color;
  final Color bgTint;
  final double size;
  final double radius;

  /// Draw on an already color-filled surface (a selected tile): the avatar
  /// becomes a translucent white chip so it doesn't vanish into the fill.
  final bool onFill;

  const CategoryAvatar({
    super.key,
    required this.categoryKey,
    required this.abbr,
    required this.color,
    required this.bgTint,
    this.size = 44,
    this.radius = 13,
    this.onFill = false,
  });

  @override
  Widget build(BuildContext context) {
    final icon = kCategoryIcons[categoryKey];
    final fg = icon != null || onFill
        ? AppColors.onFill(color)
        : AppColors.inkOn(color);

    final Color fill;
    if (onFill) {
      fill = Colors.white.withValues(alpha: 0.22);
    } else if (icon != null) {
      fill = color;
    } else {
      fill = bgTint;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        // A soft bottom edge gives the solid tiles a little depth.
        border: icon != null && !onFill
            ? Border(
                bottom: BorderSide(
                  color: Colors.black.withValues(alpha: 0.10),
                  width: 2,
                ),
              )
            : null,
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * 0.48, color: fg)
          : Text(
              abbr,
              style: AppTextStyles.labelStrong.copyWith(
                color: fg,
                fontSize: size < 36 ? 10.5 : 13,
              ),
            ),
    );
  }
}
