import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  for (final (name, c) in [
    ('light', KitColors.light),
    ('dark', KitColors.dark),
  ]) {
    final grounds = [c.background, c.surface, c.surfaceMuted];
    test('$name: text can be read on every ground', () {
      for (final ink in [c.text, c.textMuted, c.primary, c.accent, c.error]) {
        for (final ground in grounds) {
          expect(contrast(ink, ground), greaterThanOrEqualTo(4.5));
        }
      }
      for (final (ink, fill) in [
        (c.onPrimary, c.primary),
        (c.onPrimarySoft, c.primarySoft),
        (c.onAccent, c.accent),
        (c.onError, c.error),
        (c.background, c.text),
      ]) {
        expect(contrast(ink, fill), greaterThanOrEqualTo(4.5));
      }
    });
    test('$name: the edge of a control can be seen', () {
      for (final ground in grounds) {
        expect(contrast(c.outline, ground), greaterThanOrEqualTo(3));
      }
    });
  }

  test('the theme carries the kit colours', () {
    expect(
      kitTheme(Brightness.dark).extension<KitColors>(),
      same(KitColors.dark),
    );
    expect(
      kitTheme(Brightness.light).colorScheme.primary,
      KitColors.light.primary,
    );
  });
}
