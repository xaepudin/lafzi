import 'package:flutter/material.dart';

/// Warm editorial Mushaf palette — light mode.
const lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF0B5538),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFD5EFE2),
  onPrimaryContainer: Color(0xFF06291A),
  secondary: Color(0xFF4B6256),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFE4EBE4),
  onSecondaryContainer: Color(0xFF15251D),
  tertiary: Color(0xFF8C6920),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFF6E8C6),
  onTertiaryContainer: Color(0xFF2B1E04),
  error: Color(0xFFBA1A1A),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFDAD6),
  onErrorContainer: Color(0xFF410002),
  surface: Color(0xFFFAF8F2),
  onSurface: Color(0xFF1A1E1B),
  surfaceDim: Color(0xFFEAE6DA),
  surfaceBright: Color(0xFFFFFFFF),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF4F1E8),
  surfaceContainer: Color(0xFFEEEAE0),
  surfaceContainerHigh: Color(0xFFE8E3D6),
  surfaceContainerHighest: Color(0xFFE1DCCD),
  onSurfaceVariant: Color(0xFF525B54),
  outline: Color(0xFF7B837B),
  outlineVariant: Color(0xFFDDD8C8),
  inverseSurface: Color(0xFF2A302C),
  onInverseSurface: Color(0xFFF2F0E9),
  inversePrimary: Color(0xFF7DD8A4),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  surfaceTint: Color(0xFF0B5538),
);

/// Calm low-glare night reading palette — dark mode.
const darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF7DD8A4),
  onPrimary: Color(0xFF043822),
  primaryContainer: Color(0xFF114B33),
  onPrimaryContainer: Color(0xFFC5F2D6),
  secondary: Color(0xFFB3C7BA),
  onSecondary: Color(0xFF203229),
  secondaryContainer: Color(0xFF2A3B32),
  onSecondaryContainer: Color(0xFFD7E8DD),
  tertiary: Color(0xFFDFB963),
  onTertiary: Color(0xFF3A2A06),
  tertiaryContainer: Color(0xFF513D12),
  onTertiaryContainer: Color(0xFFF8E5B8),
  error: Color(0xFFFFB4AB),
  onError: Color(0xFF690005),
  errorContainer: Color(0xFF93000A),
  onErrorContainer: Color(0xFFFFDAD6),
  surface: Color(0xFF0F1411),
  onSurface: Color(0xFFECEAE3),
  surfaceDim: Color(0xFF0C100E),
  surfaceBright: Color(0xFF2E3631),
  surfaceContainerLowest: Color(0xFF151B17),
  surfaceContainerLow: Color(0xFF171E1A),
  surfaceContainer: Color(0xFF1C241F),
  surfaceContainerHigh: Color(0xFF232C26),
  surfaceContainerHighest: Color(0xFF2B352F),
  onSurfaceVariant: Color(0xFFAAB4AC),
  outline: Color(0xFF768279),
  outlineVariant: Color(0xFF2D3831),
  inverseSurface: Color(0xFFECEAE3),
  onInverseSurface: Color(0xFF1A1E1B),
  inversePrimary: Color(0xFF0B5538),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  surfaceTint: Color(0xFF7DD8A4),
);

/// Extra colors that are not part of [ColorScheme].
@immutable
class LafziColors extends ThemeExtension<LafziColors> {
  const LafziColors({
    required this.searchBackground,
    required this.cardBackground,
    required this.goldAccent,
    required this.highlight,
    required this.splashBackground,
  });

  final Color searchBackground;
  final Color cardBackground;
  final Color goldAccent;
  final Color highlight;
  final Color splashBackground;

  /// Matches the background baked into `app_icon.png`, so the splash icon
  /// blends into the splash background on every platform.
  static const splashGreen = Color(0xFF005500);

  static const light = LafziColors(
    searchBackground: Color(0xFFFFFFFF),
    cardBackground: Color(0xFFFFFFFF),
    goldAccent: Color(0xFFB88A2E),
    highlight: Color(0x66FFE082),
    splashBackground: splashGreen,
  );

  static const dark = LafziColors(
    searchBackground: Color(0xFF1B231E),
    cardBackground: Color(0xFF171E1A),
    goldAccent: Color(0xFFDFB963),
    highlight: Color(0x667A6A00),
    splashBackground: splashGreen,
  );

  @override
  LafziColors copyWith({
    Color? searchBackground,
    Color? cardBackground,
    Color? goldAccent,
    Color? highlight,
    Color? splashBackground,
  }) {
    return LafziColors(
      searchBackground: searchBackground ?? this.searchBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      goldAccent: goldAccent ?? this.goldAccent,
      highlight: highlight ?? this.highlight,
      splashBackground: splashBackground ?? this.splashBackground,
    );
  }

  @override
  LafziColors lerp(covariant ThemeExtension<LafziColors>? other, double t) {
    if (other is! LafziColors) {
      return this;
    }
    return LafziColors(
      searchBackground: Color.lerp(
        searchBackground,
        other.searchBackground,
        t,
      )!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      goldAccent: Color.lerp(goldAccent, other.goldAccent, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      splashBackground: Color.lerp(
        splashBackground,
        other.splashBackground,
        t,
      )!,
    );
  }
}

extension LafziColorsContext on BuildContext {
  LafziColors get lafziColors {
    final theme = Theme.of(this);
    return theme.extension<LafziColors>() ??
        (theme.brightness == Brightness.dark
            ? LafziColors.dark
            : LafziColors.light);
  }
}
