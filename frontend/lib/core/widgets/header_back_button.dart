import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shared header back button. Centralizes the four near-identical
/// `_BackButton` widgets that used to live in each screen so we don't have to
/// audit them individually for accessibility regressions.
///
/// Both constructors render the same dark 44×44 tile; both names are kept
/// so call sites need no change.
class HeaderBackButton extends StatelessWidget {
  final VoidCallback onTap;
  final String semanticLabel;

  const HeaderBackButton.onHero({
    super.key,
    required this.onTap,
    this.semanticLabel = 'Back',
  });

  const HeaderBackButton.onSurface({
    super.key,
    required this.onTap,
    this.semanticLabel = 'Back',
  });

  @override
  Widget build(BuildContext context) {
    // Both variants are the Color Block square: a dark tile with a light
    // chevron, full 44×44 so the visible chip is the touch target.
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              Icons.chevron_left_rounded,
              color: AppColors.ink,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

