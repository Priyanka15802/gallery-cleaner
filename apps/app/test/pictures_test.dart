@TestOn('linux')
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/src/brand.g.dart';
import 'package:app/src/widgets/share_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/visit.dart';

/// Pictures of the main screens, in every language, at normal and double text
/// size, and once in dark. When a screen was changed on purpose, draw them again and look at
/// them:
///
///     flutter test --update-goldens test/pictures_test.dart
const Set<String> _pictured = <String>{
  'welcome',
  'welcome_back',
  'permission',
  'scan_start',
  'scan',
  'scan_warm',
  'scan_battery',
  'scan_behind',
  'scan_notice',
  'scan_notice_blocked',
  'scan_over',
  'scan_few',
  'done_early',
  'scan_failed',
  'nothing_found',
  'nothing_in_some',
  'permission_some',
  'shelves',
  'shelves_news',
  'review_festivals',
  'review',
  'large_view',
  'review_not_sure',
  'review_not_sure_groups',
  'review_more',
  'review_one_group',
  'done_more_pro',
  'done_more',
  'swipe',
  'swipe_over',
  'confirm',
  'done',
  'review_eleven',
  'everything',
  'everything_pro',
  'shelves_pro',
  'done_kept',
  'done_kept_off',
  'done_rating',
  'share_card',
  'bin',
  'pro',
  'settings',
  'how',
  'how_behind',
  'privacy',
  'settings_reminders_blocked',
  'source',
  'source_iphone',
  'videos_ask',
  'videos_blocked',
  'videos',
  'videos_greetings',
  'videos_confirm',
  'videos_done',
  'space',
  'review_copies',
  'year_line',
  'year',
  'year_card',
  'year_so_far',
  'year_card_so_far',
  'screenshots',
  'screenshots_year',
  'screenshots_large',
  'posters',
  'posters_year',
  'posters_large',
  'alike',
  'alike_ticked',
  'alike_large',
  'blurred',
  'blurred_ticked',
  'blurred_large',
  'news',
  'news_year',
  'news_large',
};

void main() {
  setUpAll(loadFonts);

  for (final look in const <Look>[
    Look(locale: Locale('en')),
    Look(locale: Locale('en'), textScale: 2),
    Look(locale: Locale('hi')),
    Look(locale: Locale('hi'), textScale: 2),
    Look(locale: Locale('mr')),
    Look(locale: Locale('mr'), textScale: 2),
    Look(locale: Locale('en'), brightness: Brightness.dark),
    // Waiting for a native speaker: the pictures are what they read first.
    Look(locale: Locale('gu')),
    Look(locale: Locale('bn')),
    Look(locale: Locale('ta')),
    Look(locale: Locale('te')),
  ]) {
    testWidgets('pictures: $look', (tester) async {
      final usual = goldenFileComparator as LocalFileComparator;
      goldenFileComparator = _Eye(usual.basedir);
      addTearDown(() => goldenFileComparator = usual);
      final kind = <String>[
        look.locale.languageCode,
        '${look.textScale.toInt()}x',
        if (look.brightness == Brightness.dark) 'dark',
      ].join('_');
      await visitScreens(tester, look, (name) async {
        if (!_pictured.contains(name)) return;
        final picture = await _picture(tester);
        await expectLater(
          picture,
          matchesGoldenFile('pictures/${name}_$kind.png'),
        );
      });
    });
  }
}

/// The screen as it is now. The app's name, version and icon are covered, so
/// that a new one does not change any picture.
Future<ui.Image> _picture(WidgetTester tester) async {
  final names = <Rect>[
    for (final element
        in find
            .byWidgetPredicate(
              (w) =>
                  w is Image && w.image == const AssetImage(ShareCard.icon) ||
                  w is RichText &&
                      <String>[
                        Brand.name,
                        Brand.nameHindi,
                      ].any(w.text.toPlainText().contains),
            )
            .evaluate())
      tester.getRect(find.byElementPredicate((e) => e == element)),
  ];
  final page = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(photographed),
  );
  await tester.runAsync(() async {
    // Pictures are decoded outside the test's own clock.
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump();
  // Pictures fade in. A scan still at work never settles, so only a moment.
  await tester.pump(const Duration(milliseconds: 200));
  final image = await tester.runAsync(page.toImage);
  if (names.isEmpty) return image!;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawImage(image!, Offset.zero, Paint());
  for (final name in names) {
    canvas.drawRect(name, Paint()..color = const Color(0xFF888888));
  }
  final covered = recorder.endRecording();
  return covered.toImageSync(image.width, image.height);
}

/// Forgives what a person would not see, such as edges that another version of
/// Flutter draws a little softer.
class _Eye extends LocalFileComparator {
  _Eye(Uri folder) : super(folder.resolve('pictures_test.dart'));

  /// How far a pixel's red, green or blue may be off.
  static const int _shade = 48;

  /// The part of all pixels that may be off by more.
  static const double _part = 0.002;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final wanted = await _pixels(
      Uint8List.fromList(await getGoldenBytes(golden)),
    );
    final got = await _pixels(imageBytes);
    if (wanted.width == got.width && wanted.height == got.height) {
      final a = wanted.data;
      final b = got.data;
      var off = 0;
      for (var i = 0; i < a.length; i += 4) {
        if ((a[i] - b[i]).abs() > _shade ||
            (a[i + 1] - b[i + 1]).abs() > _shade ||
            (a[i + 2] - b[i + 2]).abs() > _shade) {
          off++;
        }
      }
      if (off <= a.length / 4 * _part) return true;
    }
    final seen =
        File.fromUri(basedir.resolve('failures/${golden.pathSegments.last}'))
          ..createSync(recursive: true)
          ..writeAsBytesSync(imageBytes);
    throw TestFailure(
      'This screen looks different from test/$golden. It is now drawn in '
      '${seen.path}. If the change is wanted, run:\n'
      'flutter test --update-goldens test/pictures_test.dart',
    );
  }

  static Future<({int width, int height, Uint8List data})> _pixels(
    Uint8List png,
  ) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    return (
      width: image.width,
      height: image.height,
      data: data!.buffer.asUint8List(),
    );
  }
}
