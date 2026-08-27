import 'package:flutter/material.dart';

/// Typography scale. Uses the platform default font family (San Francisco / Roboto)
/// for a native feel and to avoid bundling large font files. Sizes are tuned for
/// readability and consistent hierarchy.
class AppTypography {
  const AppTypography._();

  static TextTheme textTheme(Color primary, Color secondary) {
    TextStyle base(
      double size,
      FontWeight weight, {
      double height = 1.3,
      Color? color,
      double spacing = 0,
    }) => TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color ?? primary,
    );

    return TextTheme(
      displaySmall: base(30, FontWeight.w700, height: 1.2),
      headlineMedium: base(24, FontWeight.w700, height: 1.25),
      headlineSmall: base(20, FontWeight.w700, height: 1.3),
      titleLarge: base(18, FontWeight.w600),
      titleMedium: base(16, FontWeight.w600),
      titleSmall: base(14, FontWeight.w600),
      bodyLarge: base(16, FontWeight.w400, height: 1.45),
      bodyMedium: base(14, FontWeight.w400, height: 1.45, color: primary),
      bodySmall: base(12.5, FontWeight.w400, height: 1.4, color: secondary),
      labelLarge: base(14, FontWeight.w600, spacing: 0.2),
      labelMedium: base(12, FontWeight.w600, color: secondary, spacing: 0.2),
      labelSmall: base(11, FontWeight.w500, color: secondary, spacing: 0.3),
    );
  }
}
