import 'package:flutter/material.dart';

/// Neutral colors for one appearance. Brand and status colors stay the same
/// in both themes, so only these switch.
class Palette {
  const Palette({
    required this.isDark,
    required this.bg,
    required this.bgElevated,
    required this.surface,
    required this.surfaceHigh,
    required this.stroke,
    required this.strokeStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.overlay,
    required this.glassTop,
    required this.glassBottom,
    required this.shadow,
    required this.auroraStrength,
  });

  final bool isDark;
  final Color bg;
  final Color bgElevated;
  final Color surface;
  final Color surfaceHigh;
  final Color stroke;
  final Color strokeStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// Tint laid over surfaces for wells, tracks and inactive chips:
  /// white on the black theme, ink on the white theme.
  final Color overlay;
  final Color glassTop;
  final Color glassBottom;

  /// Drop shadow for cards (only visible on the white theme).
  final Color shadow;
  final double auroraStrength;

  /// Primary appearance: clean white.
  static const light = Palette(
    isDark: false,
    bg: Color(0xFFF5F6FB),
    bgElevated: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEEF0F7),
    stroke: Color(0xFFE3E6F0),
    strokeStrong: Color(0xFFCDD2E1),
    textPrimary: Color(0xFF0D1024),
    textSecondary: Color(0xFF4B5372),
    textMuted: Color(0xFF8A91AC),
    overlay: Color(0xFF1A1F3D),
    glassTop: Color(0xF2FFFFFF),
    glassBottom: Color(0xD9FFFFFF),
    shadow: Color(0x141A1F3D),
    auroraStrength: 0.45,
  );

  /// Secondary appearance: deep black.
  static const dark = Palette(
    isDark: true,
    bg: Color(0xFF050507),
    bgElevated: Color(0xFF0C0C11),
    surface: Color(0xFF14141B),
    surfaceHigh: Color(0xFF1D1D27),
    stroke: Color(0x1AFFFFFF),
    strokeStrong: Color(0x33FFFFFF),
    textPrimary: Color(0xFFF5F5FA),
    textSecondary: Color(0xFFA6A8BD),
    textMuted: Color(0xFF6B6D82),
    overlay: Color(0xFFFFFFFF),
    glassTop: Color(0x13FFFFFF),
    glassBottom: Color(0x05FFFFFF),
    shadow: Color(0x00000000),
    auroraStrength: 1,
  );
}

/// Central color tokens for the Lumora Admin design system.
abstract final class AppColors {
  static Palette palette = Palette.light;
  static Palette get _p => palette;
  static bool get isDark => _p.isDark;

  // Neutrals (follow the active theme)
  static Color get bg => _p.bg;
  static Color get bgElevated => _p.bgElevated;
  static Color get surface => _p.surface;
  static Color get surfaceHigh => _p.surfaceHigh;
  static Color get stroke => _p.stroke;
  static Color get strokeStrong => _p.strokeStrong;
  static Color get textPrimary => _p.textPrimary;
  static Color get textSecondary => _p.textSecondary;
  static Color get textMuted => _p.textMuted;
  static Color get overlay => _p.overlay;
  static Color get glassTop => _p.glassTop;
  static Color get glassBottom => _p.glassBottom;
  static Color get shadow => _p.shadow;

  // Brand
  static const primary = Color(0xFF7C5CFF);
  static const secondary = Color(0xFF00B8E6);
  static const accent = Color(0xFFFF5CAA);

  // Semantic
  static const success = Color(0xFF16C784);
  static const warning = Color(0xFFFFA826);
  static const danger = Color(0xFFFF4D6D);
  static const info = Color(0xFF3D8BFF);

  static const primaryGradient = LinearGradient(
    colors: [Color(0xFF7C5CFF), Color(0xFF00B8E6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const holoGradient = LinearGradient(
    colors: [Color(0xFF6A3CFF), Color(0xFF9D4DFF), Color(0xFFFF5CAA), Color(0xFF00D4FF)],
    stops: [0, .35, .7, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradient pairs used for product art, avatars and promo tickets.
  static const palettes = <List<Color>>[
    [Color(0xFF7C5CFF), Color(0xFF00D4FF)],
    [Color(0xFFFF5CAA), Color(0xFFFFB547)],
    [Color(0xFF00C9A7), Color(0xFF4DA3FF)],
    [Color(0xFFFF6B6B), Color(0xFFFF9A5C)],
    [Color(0xFF8E2DE2), Color(0xFFFF5CAA)],
    [Color(0xFF2EE59D), Color(0xFF00B4DB)],
    [Color(0xFFFFB547), Color(0xFFFF5C7A)],
    [Color(0xFF4568DC), Color(0xFFB06AB3)],
  ];
}
