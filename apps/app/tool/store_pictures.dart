// Draws the screenshots, the feature graphic and the icon for the stores into
// store/ready. store/make.sh runs it:
//   flutter test tool/store_pictures.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/brand.g.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'store_cards.dart';
import 'store_drawing.dart';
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

/// The gold of the icon, from the middle to the edge, and the letters on it.
const List<Color> _gold = <Color>[
  Color(0xFFFFD766),
  Color(0xFFFFC02F),
  Color(0xFFF5A41C),
];
const Color _ink = Color(0xFF3A1D00);
const Color _shade = Color(0x59461C00);

/// The camera and the cards that fly into it, drawn by store/look/make.sh.
late final ui.Image _sceneFirst;
late final ui.Image _sceneWide;

Future<ui.Image> _load(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

void main() {
  final cards = <String, StoreCards>{};

  setUpAll(() async {
    await loadStoreFonts();
    _sceneFirst = await _load('$storeFolder/look/first.png');
    _sceneWide = await _load('$storeFolder/look/wide.png');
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
    final icon = await _load('../../brand/icons/icon_1024.png');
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
        (canvas, size) => _frame(
          canvas,
          phone,
          shot,
          words[screen]!.caption,
          withCamera: screen == storeScreens.first,
        ),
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

void _paintGold(Canvas canvas, Size size) => canvas.drawRect(
  Offset.zero & size,
  Paint()
    ..shader = ui.Gradient.radial(
      size.center(Offset.zero),
      size.longestSide * 0.7,
      _gold,
      const <double>[0, 0.5, 1],
    ),
);

/// The camera and its cards as wide as [width], with a soft shadow.
void _paintScene(Canvas canvas, ui.Image scene, Offset at, double width) {
  final from =
      Offset.zero & Size(scene.width.toDouble(), scene.height.toDouble());
  final to = at & Size(width, width * scene.height / scene.width);
  final blur = width * 0.011;
  canvas
    ..drawImageRect(
      scene,
      from,
      to.shift(Offset(0, width * 0.019)),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = const ColorFilter.mode(_shade, BlendMode.srcIn)
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: blur,
          sigmaY: blur,
          tileMode: TileMode.decal,
        ),
    )
    ..drawImageRect(
      scene,
      from,
      to,
      Paint()..filterQuality = FilterQuality.medium,
    );
}

/// The caption above, and the app below it. The first picture has the camera
/// between the two, and there the app goes on below the edge.
void _frame(
  Canvas canvas,
  _Phone phone,
  ui.Image shot,
  String caption, {
  required bool withCamera,
}) {
  final width = phone.size.width;
  final captionHeight = withCamera ? width * 0.37 : phone.captionHeight;
  final sceneWidth = width * 1.083;
  final sceneHeight = sceneWidth * _sceneFirst.height / _sceneFirst.width;
  final place = withCamera
      ? phone.screen.topLeft.translate(
              0,
              captionHeight + sceneHeight * 0.9 - phone.captionHeight,
            ) &
            phone.screen.size
      : phone.screen;
  _paintGold(canvas, phone.size);
  writeInBox(
    canvas,
    caption,
    Rect.fromLTRB(
      width * 0.045,
      captionHeight * 0.1,
      width * 0.955,
      captionHeight * 0.94,
    ),
    largest: width * 0.1,
    color: _ink,
    weight: FontWeight.w800,
  );
  if (withCamera) {
    _paintScene(
      canvas,
      _sceneFirst,
      Offset((width - sceneWidth) / 2, captionHeight * 0.98),
      sceneWidth,
    );
  }
  final edge = RRect.fromRectAndRadius(place, Radius.circular(width * 0.045));
  canvas
    ..drawRRect(
      edge.shift(Offset(0, width * 0.022)),
      Paint()
        ..color = _shade
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.026),
    )
    ..save()
    ..clipRRect(edge)
    ..drawImage(shot, place.topLeft, Paint())
    ..restore();
}

/// The name and the tagline, beside the camera that washes the forwards.
Future<void> _featureGraphic(String code) async {
  const size = Size(1024, 500);
  final image = StoreCards.paint(size, (canvas, _) {
    _paintGold(canvas, size);
    _paintScene(canvas, _sceneWide, Offset.zero, size.width);
    writeInBox(
      canvas,
      code == 'en' ? Brand.name : Brand.nameHindi,
      const Rect.fromLTRB(50, 125, 512, 250),
      largest: 98,
      color: _ink,
      align: TextAlign.left,
      weight: FontWeight.w800,
    );
    writeInBox(
      canvas,
      pictureWords(code)['feature']!.caption.replaceFirst('. ', '.\n'),
      const Rect.fromLTRB(50, 250, 575, 375),
      largest: 46,
      color: _ink,
      align: TextAlign.left,
    );
  });
  _save(
    'google_play/${storeLanguages[code]}/feature_graphic.png',
    await _withoutAlpha(image),
  );
}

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
