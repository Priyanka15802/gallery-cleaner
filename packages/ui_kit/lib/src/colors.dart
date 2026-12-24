import 'package:material_ui/material_ui.dart';

/// Every colour in the app, by role. Read them with `KitColors.of(context)`.
///
/// Text roles have a contrast of at least 4.5 to 1 on [background], [surface]
/// and [surfaceMuted], and [outline] at least 3 to 1. A test holds this.
@immutable
final class KitColors extends ThemeExtension<KitColors> {
  const KitColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.text,
    required this.textMuted,
    required this.outline,
    required this.outlineSoft,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.accent,
    required this.onAccent,
    required this.error,
    required this.onError,
  });

  static const light = KitColors(
    background: Color(0xFFF4F8F9),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE6EEF1),
    text: Color(0xFF10262E),
    textMuted: Color(0xFF48606A),
    outline: Color(0xFF6A828C),
    outlineSoft: Color(0xFFD0DCE0),
    primary: Color(0xFF0B5570),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFD5F1F9),
    onPrimarySoft: Color(0xFF083F54),
    accent: Color(0xFFB3154F),
    onAccent: Color(0xFFFFFFFF),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
  );

  static const dark = KitColors(
    background: Color(0xFF0C171B),
    surface: Color(0xFF14242A),
    surfaceMuted: Color(0xFF1E323A),
    text: Color(0xFFE8F1F4),
    textMuted: Color(0xFFA9BDC5),
    outline: Color(0xFF7D949D),
    outlineSoft: Color(0xFF2C434C),
    primary: Color(0xFF8FDDF2),
    onPrimary: Color(0xFF06303F),
    primarySoft: Color(0xFF123F50),
    onPrimarySoft: Color(0xFFCDF1FB),
    accent: Color(0xFFFF9DBB),
    onAccent: Color(0xFF4D0A25),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF5C0A05),
  );

  /// The colours of the current theme. Falls back to the matching set when a
  /// screen is shown without the kit's theme.
  static KitColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<KitColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  /// Behind everything.
  final Color background;

  /// Sheets and shelves.
  final Color surface;

  /// Empty picture places and the track of a progress bar.
  final Color surfaceMuted;
  final Color text;
  final Color textMuted;

  /// The edge of something a person can press.
  final Color outline;

  /// Quiet dividing lines only.
  final Color outlineSoft;

  /// The main button, and everything that is ticked.
  final Color primary;
  final Color onPrimary;

  /// A calm fill behind a note or a guarded image.
  final Color primarySoft;
  final Color onPrimarySoft;

  /// Used rarely, for Pro.
  final Color accent;
  final Color onAccent;

  /// Something went wrong. Moving images to the bin is not an error.
  final Color error;
  final Color onError;

  @override
  KitColors copyWith() => this;

  @override
  KitColors lerp(KitColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return KitColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      outline: mix(outline, other.outline),
      outlineSoft: mix(outlineSoft, other.outlineSoft),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primarySoft: mix(primarySoft, other.primarySoft),
      onPrimarySoft: mix(onPrimarySoft, other.onPrimarySoft),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      error: mix(error, other.error),
      onError: mix(onError, other.onError),
    );
  }
}
