import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(lightScheme, LafziColors.light);
  static ThemeData dark() => _build(darkScheme, LafziColors.dark);

  static ThemeData _build(ColorScheme scheme, LafziColors extras) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // InkRipple avoids Material 3's InkSparkle GLSL fragment shader, which
      // causes tap and first-frame jank on Web (CanvasKit) and mid-range Android GPUs.
      splashFactory: InkRipple.splashFactory,
      // Avoid Material 3's ZoomPageTransitionsBuilder, which animates opacity
      // over both routes and forces full-screen saveLayer allocations every frame.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: _SlidePageTransitionsBuilder(),
          TargetPlatform.fuchsia: _SlidePageTransitionsBuilder(),
          TargetPlatform.linux: _SlidePageTransitionsBuilder(),
          TargetPlatform.windows: _SlidePageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      scaffoldBackgroundColor: scheme.surface,
      extensions: <ThemeExtension<dynamic>>[extras],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: extras.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: TextStyle(color: scheme.onSurface, fontSize: 13),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

/// Pure GPU slide transition without full-screen opacity `saveLayer` blending.
class _SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _SlidePageTransitionsBuilder();

  static final Animatable<Offset> _inTween = Tween<Offset>(
    begin: const Offset(1, 0),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) {
      return child;
    }
    return SlideTransition(
      position: animation.drive(_inTween),
      child: child,
    );
  }
}
