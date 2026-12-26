// Draws the screenshots, the feature graphic and the icon for the stores into
// store/ready. store/make.sh runs it:
//   flutter test tool/store_pictures.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/brand.g.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'store_cards.dart';
import 'store_texts.dart';

/// One set of screenshots that a store asks for.
class _Phone {
  const _Phone(this.platform, this.size, this.folder);

  final TargetPlatform platform;

  /// In pixels.
  final Size size;

  /// Inside store/ready. The language comes in place of `*`.
  final String folder;

  double get captionHeight => size.height * 0.17;

  /// Where the app is shown.
  Rect get screen => Rect.fromLTRB(
    size.width * 0.07,
    captionHeight,
    size.width * 0.93,
    size.height - size.width * 0.07,
  );
}

const List<_Phone> _phones = <_Phone>[
  _Phone(TargetPlatform.android, Size(1080, 1920), 'google_play/*'),
  _Phone(TargetPlatform.iOS, Size(1320, 2868), 'app_store/*/iphone_large'),
  _Phone(TargetPlatform.iOS, Size(1206, 2622), 'app_store/*/iphone_medium'),
];

/// How wide the app thinks its phone is.
const double _appWidth = 400;

const Key _photographed = Key('photographed');
const KitColors _colors = KitColors.light;

void main() {
  final cards = <String, StoreCards>{};

  setUpAll(() async {
    await _loadFonts();
    for (final code in storeLanguages.keys) {
      cards[code] = await StoreCards.draw(code);
    }
  });

  for (final code in storeLanguages.keys) {
    for (final phone in _phones) {
      testWidgets('${phone.folder} in $code', (tester) async {
        debugDefaultTargetPlatformOverride = phone.platform;
        try {
          await _screenshots(tester, phone, code, cards[code]!);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
    test('feature graphic in $code', () => _featureGraphic(code));
  }

  test('icon', () async {
    final codec = await ui.instantiateImageCodec(
      File('../../brand/icons/icon_1024.png').readAsBytesSync(),
    );
    final icon = (await codec.getNextFrame()).image;
    const side = 512.0;
    final small = StoreCards.paint(const Size.square(side), (canvas, size) {
      canvas.drawImageRect(
        icon,
        Offset.zero & Size(icon.width.toDouble(), icon.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    });
    // Google wants this one with an alpha channel.
    final bytes = await small.toByteData(format: ui.ImageByteFormat.png);
    _save('google_play/icon_512.png', bytes!.buffer.asUint8List());
  });
}

Future<void> _loadFonts() async {
  final anek = FontLoader('packages/ui_kit/Anek')
    ..addFont(
      rootBundle.load('packages/ui_kit/fonts/Anek-Devanagari-Latin.ttf'),
    );
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await Future.wait(<Future<void>>[anek.load(), icons.load()]);
}

/// Walks through the real app and takes a picture of each screen in
/// [storeScreens].
Future<void> _screenshots(
  WidgetTester tester,
  _Phone phone,
  String code,
  StoreCards cards,
) async {
  final place = phone.screen;
  tester.view
    ..physicalSize = place.size
    ..devicePixelRatio = place.width / _appWidth;
  addTearDown(tester.view.reset);

  final locale = Locale(code);
  final text = await AppText.delegate.load(locale);
  final words = pictureWords(code);
  final folder = phone.folder.replaceFirst('*', storeLanguages[code]!);
  final taken = <String>{};

  Future<void> take(String screen) async {
    await tester.runAsync(() async {
      // Pictures are decoded outside the test's own clock.
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pumpAndSettle();
    final page = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_photographed),
    );
    await tester.runAsync(() async {
      final shot = await page.toImage(pixelRatio: tester.view.devicePixelRatio);
      final whole = StoreCards.paint(
        phone.size,
        (canvas, size) => _frame(canvas, phone, shot, words[screen]!.caption),
      );
      _save('$folder/${screenshotName(screen)}', await _withoutAlpha(whole));
    });
    taken.add(screen);
  }

  Future<void> start(PhotoAccess access) async {
    await tester.pumpWidget(
      RepaintBoundary(
        key: _photographed,
        child: GalleryApp(
          key: UniqueKey(),
          engine: StoreGallery(
            cards,
            startAccess: access,
            behavesLikeIPhone: phone.platform == TargetPlatform.iOS,
          ),
          store: FakeStore(),
          locale: locale,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(KitButton, label);
  Finder shelf(Shelf which) =>
      find.widgetWithText(ShelfTile, text.shelf(which));
  Future<void> back() async {
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
  }

  await start(PhotoAccess.notAsked);
  await tapOn(button(text.welcomeButton));
  await take('private');

  await start(PhotoAccess.full);
  await tapOn(button(text.welcomeButton));
  await take('shelves');

  await tapOn(shelf(Shelf.protected));
  await take('safe');
  await back();

  await tapOn(shelf(Shelf.goodMorning));
  // Some are kept, so that the picture shows a choice.
  for (final i in const <int>[1, 5, 6]) {
    await tester.tap(find.byType(ImageTile).at(i));
  }
  await tester.pumpAndSettle();
  await take('review');

  await tester.longPress(find.byType(ImageTile).first);
  await tester.pumpAndSettle();
  await take('why');
  await back();

  await tapOn(button(text.reviewMove));
  await take('confirm');

  expect(taken, storeScreens.toSet());
}

/// The caption above, and the app below it.
void _frame(Canvas canvas, _Phone phone, ui.Image shot, String caption) {
  final width = phone.size.width;
  final place = phone.screen;
  canvas.drawRect(Offset.zero & phone.size, Paint()..color = _colors.primary);
  _write(
    canvas,
    caption,
    Rect.fromLTRB(
      place.left,
      phone.captionHeight * 0.12,
      place.right,
      phone.captionHeight * 0.9,
    ),
    largest: width * 0.075,
    color: _colors.onPrimary,
  );
  canvas
    ..save()
    ..clipRRect(RRect.fromRectAndRadius(place, Radius.circular(width * 0.045)))
    ..drawImage(shot, place.topLeft, Paint())
    ..restore();
}

/// The name and the tagline, beside greeting cards and one photo.
Future<void> _featureGraphic(String code) async {
  const size = Size(1024, 500);
  final image = StoreCards.paint(size, (canvas, _) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _colors.primary);

    void card(
      void Function(Canvas, Size) draw,
      Offset middle,
      double turn,
      Size card,
    ) {
      final edge = RRect.fromRectAndRadius(
        Offset.zero & card,
        const Radius.circular(14),
      );
      canvas
        ..save()
        ..translate(middle.dx, middle.dy)
        ..rotate(turn)
        ..translate(-card.width / 2, -card.height / 2)
        ..drawRRect(edge.inflate(7), Paint()..color = const Color(0xFFFFFFFF))
        ..clipRRect(edge);
      draw(canvas, card);
      canvas.restore();
    }

    final cards = StoreCards.forFeature(code);
    card(cards[0], const Offset(628, 185), -0.2, const Size(150, 180));
    card(cards[1], const Offset(922, 170), 0.1, const Size(150, 180));
    card(cards[2], const Offset(622, 345), 0.08, const Size(150, 150));
    card(StoreCards.photo, const Offset(766, 280), -0.04, const Size(200, 240));

    _write(
      canvas,
      code == 'en' ? Brand.name : Brand.nameHindi,
      const Rect.fromLTRB(70, 130, 540, 240),
      largest: 84,
      color: _colors.onPrimary,
      align: TextAlign.left,
    );
    _write(
      canvas,
      pictureWords(code)['feature']!.caption.replaceFirst('. ', '.\n'),
      const Rect.fromLTRB(70, 250, 540, 370),
      largest: 40,
      color: _colors.primarySoft,
      align: TextAlign.left,
    );
  });
  _save(
    'google_play/${storeLanguages[code]}/feature_graphic.png',
    await _withoutAlpha(image),
  );
}

/// Words in the middle of [box], smaller when they would not fit, so that a
/// longer name needs no change here.
void _write(
  Canvas canvas,
  String words,
  Rect box, {
  required double largest,
  required Color color,
  TextAlign align = TextAlign.center,
}) {
  for (var size = largest; size > 8; size *= 0.95) {
    final painter = TextPainter(
      text: TextSpan(
        text: words,
        style: KitType.title.copyWith(fontSize: size, color: color),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: box.width, maxWidth: box.width);
    final widest = words
        .split(RegExp(r'\s'))
        .map((word) => _widthOf(word, size))
        .reduce(max);
    if (painter.height > box.height || widest > box.width) continue;
    // As narrow as it goes without another line, so that no word is left
    // alone on the last one.
    final height = painter.height;
    var width = box.width;
    while (width * 0.97 > widest) {
      painter.layout(maxWidth: width * 0.97);
      if (painter.height > height) break;
      width *= 0.97;
    }
    painter.layout(minWidth: width, maxWidth: width);
    final left = align == TextAlign.left ? box.left : box.center.dx - width / 2;
    painter.paint(canvas, Offset(left, box.center.dy - painter.height / 2));
    return;
  }
  throw StateError('"$words" does not fit');
}

double _widthOf(String word, double size) => (TextPainter(
  text: TextSpan(
    text: word,
    style: KitType.title.copyWith(fontSize: size),
  ),
  textDirection: TextDirection.ltr,
)..layout()).width;

void _save(String path, Uint8List bytes) => File('$storeFolder/ready/$path')
  ..createSync(recursive: true)
  ..writeAsBytesSync(bytes);

/// A PNG with red, green and blue only. Both stores refuse an alpha channel,
/// and Flutter always writes one.
Future<Uint8List> _withoutAlpha(ui.Image image) async {
  final width = image.width;
  final height = image.height;
  final pixels = (await image.toByteData())!.buffer.asUint8List();
  final row = width * 3;
  final rows = Uint8List((row + 1) * height);
  var before = Uint8List(row);
  var now = Uint8List(row);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final from = (y * width + x) * 4;
      now[x * 3] = pixels[from];
      now[x * 3 + 1] = pixels[from + 1];
      now[x * 3 + 2] = pixels[from + 2];
    }
    // Filter 2: only what is different from the row above. Makes the file
    // small, because most of a screen is plain.
    final start = y * (row + 1);
    rows[start] = 2;
    for (var i = 0; i < row; i++) {
      rows[start + 1 + i] = now[i] - before[i];
    }
    (before, now) = (now, before);
  }
  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  return (BytesBuilder()
        ..add(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        ..add(_chunk('IHDR', header.buffer.asUint8List()))
        ..add(_chunk('IDAT', ZLibCodec(level: 9).encode(rows)))
        ..add(_chunk('IEND', const <int>[])))
      .takeBytes();
}

Uint8List _chunk(String name, List<int> data) {
  final body = Uint8List.fromList(<int>[...name.codeUnits, ...data]);
  final length = ByteData(4)..setUint32(0, data.length);
  final check = ByteData(4)..setUint32(0, _crc(body));
  return (BytesBuilder()
        ..add(length.buffer.asUint8List())
        ..add(body)
        ..add(check.buffer.asUint8List()))
      .takeBytes();
}

int _crc(Uint8List data) {
  var crc = 0xFFFFFFFF;
  for (final byte in data) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc.isOdd ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
