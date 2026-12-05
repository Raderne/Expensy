import 'package:flutter/material.dart';

/// Surface, text, tint and effect tokens, resolved via `context.colors` or
/// the matching `AppColors` getters. Brand and category colors are const in
/// [AppColors].
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.ink,
    required this.inkMid,
    required this.inkLight,
    required this.inkFaint,
    required this.primaryLight,
    required this.accentLight,
    required this.successLight,
    required this.dangerLight,
    required this.primaryInk,
    required this.accentInk,
    required this.successInk,
    required this.dangerInk,
    required this.shadow,
    required this.scrim,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassBorder,
    required this.glassHighlight,
    required this.glassBlur,
    required this.ambientOpacity,
  });

  // Surfaces
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;

  // Ink (text)
  final Color ink;
  final Color inkMid;
  final Color inkLight;
  final Color inkFaint;

  // Brand tints (backgrounds for chips/badges)
  final Color primaryLight;
  final Color accentLight;
  final Color successLight;
  final Color dangerLight;

  // Brand ink (legible brand-colored text/icons sitting on the tints above;
  // brightened in dark themes where the saturated brand hues read poorly).
  final Color primaryInk;
  final Color accentInk;
  final Color successInk;
  final Color dangerInk;

  // Effects
  final Color shadow;
  final Color scrim;
  final Color shimmerBase;
  final Color shimmerHighlight;

  // Glassmorphism — frosted-glass surface tokens consumed by `GlassCard`.
  // [glassFill] is the translucent body wash; [glassFillStrong] is a denser
  // variant for cards that need more legibility (e.g. transaction ledgers).
  // [glassBorder] is the hairline inner border; [glassHighlight] is the soft
  // top sheen. [glassBlur] is the BackdropFilter sigma. [ambientOpacity] scales
  // the colored glow blobs painted by `AmbientBackground` (dimmed in Light so
  // the wash doesn't muddy a bright background).
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassBorder;
  final Color glassHighlight;
  final double glassBlur;
  final double ambientOpacity;

  /// The app's only palette: dark "Color Block". Flat cards on a near-black
  /// ground; the glass tokens are kept but resolve to solid, unblurred cards.
  static const dark = AppPalette(
    background: Color(0xFF0E0E12),
    surface: Color(0xFF18181F),
    surfaceAlt: Color(0xFF22222B),
    border: Color(0xFF2E2E39),
    ink: Color(0xFFF5F5F7),
    inkMid: Color(0xFFC9C8D3),
    inkLight: Color(0xFFA09FAD),
    inkFaint: Color(0xFF3A3A47),
    primaryLight: Color(0xFF241D45),
    accentLight: Color(0xFF262E14),
    successLight: Color(0xFF13291E),
    dangerLight: Color(0xFF2E1A1C),
    primaryInk: Color(0xFFA99BFF),
    accentInk: Color(0xFFC8F560),
    successInk: Color(0xFF3DDC97),
    dangerInk: Color(0xFFFF8A8F),
    shadow: Color(0x66000000),
    scrim: Color(0x99000000),
    shimmerBase: Color(0xFF22222B),
    shimmerHighlight: Color(0xFF2E2E39),
    glassFill: Color(0xFF18181F),
    glassFillStrong: Color(0xFF18181F),
    glassBorder: Color(0x0FFFFFFF),
    glassHighlight: Color(0x00000000),
    glassBlur: 0,
    ambientOpacity: 0,
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? ink,
    Color? inkMid,
    Color? inkLight,
    Color? inkFaint,
    Color? primaryLight,
    Color? accentLight,
    Color? successLight,
    Color? dangerLight,
    Color? primaryInk,
    Color? accentInk,
    Color? successInk,
    Color? dangerInk,
    Color? shadow,
    Color? scrim,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? glassFill,
    Color? glassFillStrong,
    Color? glassBorder,
    Color? glassHighlight,
    double? glassBlur,
    double? ambientOpacity,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMid: inkMid ?? this.inkMid,
      inkLight: inkLight ?? this.inkLight,
      inkFaint: inkFaint ?? this.inkFaint,
      primaryLight: primaryLight ?? this.primaryLight,
      accentLight: accentLight ?? this.accentLight,
      successLight: successLight ?? this.successLight,
      dangerLight: dangerLight ?? this.dangerLight,
      primaryInk: primaryInk ?? this.primaryInk,
      accentInk: accentInk ?? this.accentInk,
      successInk: successInk ?? this.successInk,
      dangerInk: dangerInk ?? this.dangerInk,
      shadow: shadow ?? this.shadow,
      scrim: scrim ?? this.scrim,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      glassFill: glassFill ?? this.glassFill,
      glassFillStrong: glassFillStrong ?? this.glassFillStrong,
      glassBorder: glassBorder ?? this.glassBorder,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      glassBlur: glassBlur ?? this.glassBlur,
      ambientOpacity: ambientOpacity ?? this.ambientOpacity,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMid: Color.lerp(inkMid, other.inkMid, t)!,
      inkLight: Color.lerp(inkLight, other.inkLight, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      accentLight: Color.lerp(accentLight, other.accentLight, t)!,
      successLight: Color.lerp(successLight, other.successLight, t)!,
      dangerLight: Color.lerp(dangerLight, other.dangerLight, t)!,
      primaryInk: Color.lerp(primaryInk, other.primaryInk, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      successInk: Color.lerp(successInk, other.successInk, t)!,
      dangerInk: Color.lerp(dangerInk, other.dangerInk, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(
        shimmerHighlight,
        other.shimmerHighlight,
        t,
      )!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassFillStrong: Color.lerp(glassFillStrong, other.glassFillStrong, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      glassBlur: lerpDouble(glassBlur, other.glassBlur, t),
      ambientOpacity: lerpDouble(ambientOpacity, other.ambientOpacity, t),
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

/// Resolves the active [AppPalette] for the current theme.
extension AppColorsX on BuildContext {
  AppPalette get colors =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}
