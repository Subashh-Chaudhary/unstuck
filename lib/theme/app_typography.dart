import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography definitions matching the Boutique theme (Prompt 2 output)
abstract class AppTypography {
  // Display Large - Playfair Display (48px / 700)
  static TextStyle get displayLarge => GoogleFonts.playfairDisplay(
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -0.02 * 48,
        color: AppColors.onSurface,
      );

  // Headline Medium - Playfair Display (32px / 600)
  static TextStyle get headlineMedium => GoogleFonts.playfairDisplay(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: AppColors.onSurface,
      );

  // Headline Small - Playfair Display (24px / 500)
  static TextStyle get headlineSmall => GoogleFonts.playfairDisplay(
        fontSize: 24,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: AppColors.onSurface,
      );

  // Body Large Excerpt - Playfair Display Italic (20px / 400)
  static TextStyle get excerptItalic => GoogleFonts.playfairDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w400,
        fontStyle: FontStyle.italic,
        height: 1.6,
        color: AppColors.onSurface,
      );

  // Body Medium - Playfair Display (17px / 400)
  static TextStyle get bodyMedium => GoogleFonts.playfairDisplay(
        fontSize: 17,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: AppColors.onSurface,
      );

  // Body AI Explanation - Inter (16px / 400)
  static TextStyle get bodyAi => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.onSurfaceVariant,
      );

  // Body Sans / Paragraph - Inter (15px / 400)
  static TextStyle get bodySans => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: AppColors.onSurfaceVariant,
      );

  // Label Medium - Inter (13px / 400)
  static TextStyle get labelMedium => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 18 / 13,
        color: AppColors.onSurfaceVariant,
      );

  // Label Caps - Inter Uppercase Tracking (11px / 600)
  static TextStyle get labelCaps => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 16 / 11,
        letterSpacing: 0.12 * 11,
        color: AppColors.onSurfaceVariant,
      );

  // Label Small - Inter (13px / 500)
  static TextStyle get labelSmall => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 16 / 13,
        letterSpacing: 0.02 * 13,
        color: AppColors.onSurfaceVariant,
      );

  /// Create full TextTheme for MaterialApp (Dark Mode)
  static TextTheme get textTheme => TextTheme(
        displayLarge: displayLarge,
        headlineMedium: headlineMedium,
        headlineSmall: headlineSmall,
        bodyLarge: excerptItalic,
        bodyMedium: bodyMedium,
        bodySmall: bodySans,
        labelMedium: labelMedium,
        labelSmall: labelSmall,
      );

  /// Create full TextTheme for MaterialApp (Light Mode / Parchment Paper)
  static TextTheme get lightTextTheme {
    const darkInk = Color(0xFF1D1A16);
    const bodyInk = Color(0xFF2C2722);
    const mutedInk = Color(0xFF6B645A);

    return TextTheme(
      displayLarge: GoogleFonts.playfairDisplay(
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -0.02 * 48,
        color: darkInk,
      ),
      headlineMedium: GoogleFonts.playfairDisplay(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: darkInk,
      ),
      headlineSmall: GoogleFonts.playfairDisplay(
        fontSize: 24,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: darkInk,
      ),
      bodyLarge: GoogleFonts.playfairDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w400,
        fontStyle: FontStyle.italic,
        height: 1.6,
        color: bodyInk,
      ),
      bodyMedium: GoogleFonts.playfairDisplay(
        fontSize: 17,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: bodyInk,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: mutedInk,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 18 / 13,
        color: mutedInk,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 16 / 13,
        letterSpacing: 0.02 * 13,
        color: mutedInk,
      ),
    );
  }
}
