import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Top header band behind screen heroes. In the Color Block look it is the
/// flat page ground (the color lives in the blocks inside it), kept as one
/// widget so every hero screen stays consistent.
class HeroGradient extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const HeroGradient({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 0, 20, 24),
  });

  /// Shared so the collapsing-hero sliver paints an identical background.
  static const BoxDecoration decoration = BoxDecoration(
    color: AppColors.ground,
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: decoration,
      child: Padding(padding: padding, child: child),
    );
  }
}
