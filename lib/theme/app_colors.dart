import 'package:flutter/material.dart';

/// Design system color tokens from the Boutique theme (Prompt 2 output)
abstract class AppColors {
  // Surface & Background Colors
  static const Color background = Color(0xFF131315);
  static const Color surface = Color(0xFF131315);
  static const Color surfaceDim = Color(0xFF131315);
  static const Color surfaceBright = Color(0xFF39393B);
  static const Color surfaceContainerLowest = Color(0xFF0E0E10);
  static const Color surfaceContainerLow = Color(0xFF1B1B1D);
  static const Color surfaceContainer = Color(0xFF201F21);
  static const Color surfaceContainerHigh = Color(0xFF2A2A2C);
  static const Color surfaceContainerHighest = Color(0xFF353437);
  static const Color surfaceVariant = Color(0xFF353437);
  static const Color surfaceTint = Color(0xFFCFC5B5);

  static const Color inverseSurface = Color(0xFFE5E1E4);
  static const Color inverseOnSurface = Color(0xFF313032);

  // Primary Colors (Parchment & Champagne Gold)
  static const Color primary = Color(0xFFEEE3D2);
  static const Color primaryContainer = Color(0xFFD1C7B7);
  static const Color primaryFixed = Color(0xFFECE1D1);
  static const Color primaryFixedDim = Color(0xFFCFC5B5);
  static const Color onPrimary = Color(0xFF353025);
  static const Color onPrimaryContainer = Color(0xFF5A5346);
  static const Color onPrimaryFixed = Color(0xFF201B11);
  static const Color onPrimaryFixedVariant = Color(0xFF4C463A);
  static const Color inversePrimary = Color(0xFF655E51);
  static const Color accentGold = Color(0xFFE5A93C);

  // Secondary Colors (Cool Platinum / Silver)
  static const Color secondary = Color(0xFFC8C6C8);
  static const Color secondaryContainer = Color(0xFF474649);
  static const Color secondaryFixed = Color(0xFFE4E2E4);
  static const Color secondaryFixedDim = Color(0xFFC8C6C8);
  static const Color onSecondary = Color(0xFF303032);
  static const Color onSecondaryContainer = Color(0xFFB7B4B7);
  static const Color onSecondaryFixed = Color(0xFF1B1B1D);
  static const Color onSecondaryFixedVariant = Color(0xFF474649);

  // Tertiary Colors (Subtle Lavender Slate)
  static const Color tertiary = Color(0xFFE6E3ED);
  static const Color tertiaryContainer = Color(0xFFCAC7D1);
  static const Color tertiaryFixed = Color(0xFFE4E1EB);
  static const Color tertiaryFixedDim = Color(0xFFC8C5CF);
  static const Color onTertiary = Color(0xFF303037);
  static const Color onTertiaryContainer = Color(0xFF54535B);
  static const Color onTertiaryFixed = Color(0xFF1B1B22);
  static const Color onTertiaryFixedVariant = Color(0xFF47464E);

  // Text & Border Colors
  static const Color onBackground = Color(0xFFE5E1E4);
  static const Color onSurface = Color(0xFFE5E1E4);
  static const Color onSurfaceVariant = Color(0xFFCDC5BB);
  static const Color outline = Color(0xFF969086);
  static const Color outlineVariant = Color(0xFF4B463E);
  static const Color cardBorder = Color(0xFF28282A);

  // Error Colors
  static const Color error = Color(0xFFFFB4AB);
  static const Color errorContainer = Color(0xFF93000A);
  static const Color onError = Color(0xFF690005);
  static const Color onErrorContainer = Color(0xFFFFDAD6);
}
