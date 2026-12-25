import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';
import 'type.dart';

/// The whole look, for `MaterialApp(theme:, darkTheme:)`.
ThemeData kitTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? KitColors.dark : KitColors.light;
  final text = KitType.theme(c.text);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primarySoft,
    onPrimaryContainer: c.onPrimarySoft,
    secondary: c.primary,
    onSecondary: c.onPrimary,
    secondaryContainer: c.primarySoft,
    onSecondaryContainer: c.onPrimarySoft,
    tertiary: c.accent,
    onTertiary: c.onAccent,
    error: c.error,
    onError: c.onError,
    surface: c.background,
    onSurface: c.text,
    onSurfaceVariant: c.textMuted,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surface,
    surfaceContainerHighest: c.surfaceMuted,
    outline: c.outline,
    outlineVariant: c.outlineSoft,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    textTheme: text,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.text,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      constraints: const BoxConstraints(maxWidth: KitSpace.page),
      backgroundColor: c.surface,
      surfaceTintColor: const Color(0x00000000),
      shape: const RoundedRectangleBorder(borderRadius: KitShape.sheet),
    ),
    // Turned round, so that a message stands out in light and dark alike.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.text,
      contentTextStyle: KitType.body.copyWith(color: c.background),
      shape: const RoundedRectangleBorder(borderRadius: KitShape.button),
      elevation: 0,
    ),
    dividerTheme: DividerThemeData(color: c.outlineSoft, space: 1),
  );
}
