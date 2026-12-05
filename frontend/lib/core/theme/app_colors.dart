import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Design tokens for the dark-only "Color Block" look: a near-black ground,
/// flat dark cards, and solid saturated blocks with dark text on them.
///
/// Rules of thumb:
/// - surfaces / text / tints → the theme-variant getters ([background], [ink]…)
/// - a solid colored block → its color + [onFill] (or [onBlock]) for content
/// - actions and good news → [accent] (lime) with [onAccent]
/// Never hard-code hex in widgets.
@immutable
class AppColors {
  const AppColors._();

  /// The one palette. Kept behind getters so widgets read `AppColors.x` the
  /// same way whether a value is const or palette-backed.
  static const AppPalette active = AppPalette.dark;

  // ── Brand (const) ──────────────────────────────────────────────────────────
  /// Violet brand block (Home budget hero, primary buttons). White on it.
  static const Color primary = Color(0xFF6C4BFF);
  static const Color primaryDark = Color(0xFF5B3DF0);
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Lime: the action color (add button, save, "on pace").
  static const Color accent = Color(0xFFC8F560);
  static const Color onAccent = Color(0xFF0E0E12);

  static const Color success = Color(0xFF3DDC97);
  static const Color danger = Color(0xFFF0505A);

  /// Text/icons on any bright solid block (category tiles, goal blocks).
  static const Color onBlock = Color(0xFF0E0E12);

  /// Page ground, const so decorations can use it in const contexts.
  static const Color ground = Color(0xFF0E0E12);

  // ── Theme-variant (resolve against [active]) ───────────────────────────────
  static Color get background => active.background;
  static Color get surface => active.surface;
  static Color get surfaceAlt => active.surfaceAlt;
  static Color get border => active.border;
  static Color get ink => active.ink;
  static Color get inkMid => active.inkMid;
  static Color get inkLight => active.inkLight;
  static Color get inkFaint => active.inkFaint;
  static Color get primaryLight => active.primaryLight;
  static Color get accentLight => active.accentLight;
  static Color get successLight => active.successLight;
  static Color get dangerLight => active.dangerLight;
  static Color get primaryInk => active.primaryInk;
  static Color get accentInk => active.accentInk;
  static Color get successInk => active.successInk;
  static Color get dangerInk => active.dangerInk;
  static Color get shadow => active.shadow;
  static Color get scrim => active.scrim;
  static Color get shimmerBase => active.shimmerBase;
  static Color get shimmerHighlight => active.shimmerHighlight;
  static Color get glassFill => active.glassFill;
  static Color get glassFillStrong => active.glassFillStrong;
  static Color get glassBorder => active.glassBorder;
  static Color get glassHighlight => active.glassHighlight;
  static double get glassBlur => active.glassBlur;
  static double get ambientOpacity => active.ambientOpacity;

  // Curated picker palette — must match CATEGORY_PALETTE in backend/src/schemas/categories.ts
  static const List<Color> categoryPalette = [
    Color(0xFFF56B1E),
    Color(0xFFFBBF24),
    Color(0xFF16A34A),
    Color(0xFF0891B2),
    Color(0xFF1B45D0),
    Color(0xFF6366F1),
    Color(0xFF7C3AED),
    Color(0xFF8B5CF6),
    Color(0xFFDB2777),
    Color(0xFFE11D48),
    Color(0xFFDC2626),
    Color(0xFF64748B),
    Color(0xFF0F766E),
    Color(0xFFB45309),
  ];

  static const List<String> categoryPaletteHex = [
    '#F56B1E',
    '#FBBF24',
    '#16A34A',
    '#0891B2',
    '#1B45D0',
    '#6366F1',
    '#7C3AED',
    '#8B5CF6',
    '#DB2777',
    '#E11D48',
    '#DC2626',
    '#64748B',
    '#0F766E',
    '#B45309',
  ];

  // System category colors (key → solid block color, dark tint behind
  // glyphs). Bright enough that [onBlock] text sits on them.
  static const Map<String, CategoryColor> categories = {
    'food': CategoryColor(Color(0xFFFF7A2F), Color(0xFF3A2418)),
    'travel': CategoryColor(Color(0xFF2DD4BF), Color(0xFF163430)),
    'shop': CategoryColor(Color(0xFFA78BFA), Color(0xFF2A2540)),
    'health': CategoryColor(Color(0xFFFB7185), Color(0xFF3A2229)),
    'fun': CategoryColor(Color(0xFFFF4D8D), Color(0xFF3B1E2C)),
    'home': CategoryColor(Color(0xFF38BDF8), Color(0xFF17303D)),
    'subscriptions': CategoryColor(Color(0xFFFBBF24), Color(0xFF3A3018)),
  };

  /// Hues bright enough to need dark text when used as a solid fill.
  static bool isLightHue(Color c) => c.computeLuminance() > 0.25;

  /// A hue drawn as text/glyph on the dark ground or its own dark tint. Deep
  /// custom hues (navy, slate) are lifted so they stay readable on near-black.
  static Color inkOn(Color c) {
    if (c.computeLuminance() > 0.12) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness(0.68).toColor();
  }

  /// Foreground for content on a solid fill of [c].
  static Color onFill(Color c) => isLightHue(c) ? onBlock : Colors.white;
}

@immutable
class CategoryColor {
  final Color color;
  final Color bgTint;
  const CategoryColor(this.color, this.bgTint);
}
