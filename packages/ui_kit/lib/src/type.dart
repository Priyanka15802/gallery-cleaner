import 'package:material_ui/material_ui.dart';

/// Text styles. One family, Anek, covers English and Hindi with one design.
abstract final class KitType {
  static const _family = 'Anek';

  static TextStyle _style(double size, int weight, double height) => TextStyle(
    fontFamily: _family,
    package: 'ui_kit',
    fontSize: size,
    fontWeight: FontWeight(weight),
    fontVariations: [FontVariation.weight(weight.toDouble())],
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
