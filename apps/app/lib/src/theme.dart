import 'package:material_ui/material_ui.dart';

/// A plain look until `packages/ui_kit` (task B1) takes over here.
ThemeData appTheme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF0B6E69),
    brightness: brightness,
  ),
);
