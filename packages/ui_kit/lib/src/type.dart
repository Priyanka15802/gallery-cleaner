import 'package:material_ui/material_ui.dart';

/// Text styles. One family, Anek, covers English and Hindi with one design.
abstract final class KitType {
  static const _family = 'Anek';
  static const _scripts = <String>[
    'AnekGujarati',
    'AnekBangla',
    'AnekTamil',
    'AnekTelugu',
  ];

  static TextStyle _style(double size, int weight, double height) => TextStyle(
    fontFamily: _family,
    // Only for letters Anek Devanagari does not have. The phone's own fonts
    // draw these scripts; tests load Anek's matching fonts under these names.
    fontFamilyFallback: _scripts,
    package: 'ui_kit',
    fontSize: size,
    // Enough for a variable font too. Its axis is not set by hand, or the
    // phone's "Bold text" would change nothing.
    fontWeight: FontWeight(weight),
    height: height,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
  );

  /// The large count on Reveal and Done.
  static final number = _style(
    56,
    700,
    1.15,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// One per screen.
  static final title = _style(30, 700, 1.3);
  static final heading = _style(22, 700, 1.35);
  static final label = _style(18, 600, 1.35);
  static final body = _style(18, 400, 1.5);
  static final small = _style(16, 400, 1.45);

  /// True when the person reads with so large a text that things side by side
  /// should go one under another.
  static bool isLarge(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) > 14;

  static TextTheme theme(Color color) => TextTheme(
    displayLarge: number,
    displayMedium: number,
    displaySmall: number,
    headlineLarge: title,
    headlineMedium: title,
    headlineSmall: heading,
    titleLarge: heading,
    titleMedium: label,
    titleSmall: label,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: small,
    labelLarge: label,
    labelMedium: small,
    labelSmall: small,
  ).apply(bodyColor: color, displayColor: color);
}
