import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';
import 'app_spacing.dart';

/// Complete ThemeData builder for Boutique Theme
abstract class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onTertiary,
        tertiaryContainer: AppColors.tertiaryContainer,
        onTertiaryContainer: AppColors.onTertiaryContainer,
        error: AppColors.error,
        onError: AppColors.onError,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        surfaceDim: AppColors.surfaceDim,
        surfaceBright: AppColors.surfaceBright,
        surfaceContainerLowest: AppColors.surfaceContainerLowest,
        surfaceContainerLow: AppColors.surfaceContainerLow,
        surfaceContainer: AppColors.surfaceContainer,
        surfaceContainerHigh: AppColors.surfaceContainerHigh,
        surfaceContainerHighest: AppColors.surfaceContainerHighest,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
        inverseSurface: AppColors.inverseSurface,
        onInverseSurface: AppColors.inverseOnSurface,
        inversePrimary: AppColors.inversePrimary,
        surfaceTint: AppColors.surfaceTint,
      ),

      // Text Theme
      textTheme: AppTypography.textTheme,

      // AppBar Theme
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.primary),
        actionsIconTheme: IconThemeData(color: AppColors.primary),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusLg,
          side: const BorderSide(color: AppColors.cardBorder, width: 1.0),
        ),
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: AppColors.onPrimaryContainer,
        elevation: 4,
        shape: CircleBorder(),
      ),

      // Navigation Bar / Bottom Sheet Theme
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceContainer,
        modalBackgroundColor: AppColors.surfaceContainer,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // Divider Theme
      dividerTheme: const DividerThemeData(
        color: AppColors.outlineVariant,
        thickness: 1,
        space: 1,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(
        color: AppColors.onSurfaceVariant,
        size: 24,
      ),
    );
  }

  /// Warm literary parchment light theme
  static ThemeData get lightTheme {
    const paperBackground = Color(0xFFFBF8F2);
    const paperSurface = Color(0xFFFAF7F0);
    const containerLow = Color(0xFFF3ECE1);
    const container = Color(0xFFEBE3D5);
    const containerHigh = Color(0xFFE2D9C9);
    const containerHighest = Color(0xFFD9CFBE);
    const darkInk = Color(0xFF1F1D19);
    const mutedInk = Color(0xFF635C52);
    const lightBorder = Color(0xFFE0D8C8);
    const primaryChampagne = Color(0xFF423420);
    const primaryContainerChampagne = Color(0xFFECDBC8);
    const accentAmber = Color(0xFFB57C1E);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: paperBackground,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primaryChampagne,
        onPrimary: Color(0xFFFAF7F2),
        primaryContainer: primaryContainerChampagne,
        onPrimaryContainer: Color(0xFF2A1F10),
        secondary: Color(0xFF6B655D),
        onSecondary: Color(0xFFFAF7F2),
        secondaryContainer: Color(0xFFE8E0D4),
        onSecondaryContainer: Color(0xFF25211B),
        tertiary: Color(0xFF5B5866),
        onTertiary: Color(0xFFFAF7F2),
        tertiaryContainer: Color(0xFFE2DFEC),
        onTertiaryContainer: Color(0xFF1E1C26),
        error: Color(0xFFBA1A1A),
        onError: Colors.white,
        errorContainer: Color(0xFFFFDAD6),
        onErrorContainer: Color(0xFF410002),
        surface: paperSurface,
        onSurface: darkInk,
        surfaceDim: Color(0xFFEDE6DA),
        surfaceBright: Colors.white,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: containerLow,
        surfaceContainer: container,
        surfaceContainerHigh: containerHigh,
        surfaceContainerHighest: containerHighest,
        onSurfaceVariant: mutedInk,
        outline: Color(0xFF8A8275),
        outlineVariant: lightBorder,
        inverseSurface: Color(0xFF33302B),
        onInverseSurface: Color(0xFFF7F2E9),
        inversePrimary: AppColors.primary,
        surfaceTint: accentAmber,
      ),

      // Text Theme
      textTheme: AppTypography.lightTextTheme,

      // AppBar Theme
      appBarTheme: const AppBarTheme(
        backgroundColor: paperBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: darkInk),
        actionsIconTheme: IconThemeData(color: darkInk),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: container,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusLg,
          side: const BorderSide(color: lightBorder, width: 1.0),
        ),
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryContainerChampagne,
        foregroundColor: Color(0xFF2A1F10),
        elevation: 4,
        shape: CircleBorder(),
      ),

      // Navigation Bar / Bottom Sheet Theme
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: paperSurface,
        modalBackgroundColor: paperSurface,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // Divider Theme
      dividerTheme: const DividerThemeData(
        color: lightBorder,
        thickness: 1,
        space: 1,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(
        color: mutedInk,
        size: 24,
      ),
    );
  }
}
