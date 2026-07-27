import 'package:flutter/material.dart';

/// Spacing, Margin, Padding, and Radius Tokens for Boutique theme
abstract class AppSpacing {
  static const double unit = 8.0;
  static const double gutter = 24.0;
  static const double pageMargin = 32.0;
  static const double containerPadding = 32.0;
  static const double sectionGap = 64.0;
  static const double touchTargetMin = 44.0;

  // Radius Tokens
  static const double radiusXs = 2.0;
  static const double radiusSm = 4.0;
  static const double radiusLg = 8.0;
  static const double radiusXl = 12.0;
  static const double radiusFull = 999.0;

  static const BorderRadius borderRadiusXs = BorderRadius.all(Radius.circular(radiusXs));
  static const BorderRadius borderRadiusSm = BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius borderRadiusLg = BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius borderRadiusXl = BorderRadius.all(Radius.circular(radiusXl));
  static const BorderRadius borderRadiusFull = BorderRadius.all(Radius.circular(radiusFull));
}
