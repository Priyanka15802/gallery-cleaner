// Films the app into out/film, one frame at a time. store/film.sh runs it:
//   flutter test -j 3 tool/film_en.dart tool/film_hi.dart tool/film_mr.dart
// One phone in one language, to try something:
//   flutter test tool/film_en.dart --name android
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/brand.g.dart';
import 'package:app/src/state/phone_tired.dart';
import 'package:app/src/widgets/large_view.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'film_gallery.dart';
import '../test/support/move.dart';
import 'store_cards.dart';
import 'store_drawing.dart';
import 'store_texts.dart';

const String _folder = '../../out/film';
const int _framesPerSecond = 30;

/// As the app sees its phone. At two pixels each it is as large as in the
/// films that people see upright, so nothing there is scaled.
const Size _app = Size(390, 780);
const double _pixels = 2;

/// How round the corners of the phone are.
const double _corner = 18;

const Key _filmed = Key('filmed');
const KitColors _colors = KitColors.light;

/// Where a film goes, and what its place asks for.
enum _Cut {
  /// WhatsApp and other chats.
  chat(
    TargetPlatform.android,
    Size(1080, 1920),
    phone: Rect.fromLTWH(150, 310, 780, 1560),
    words: Rect.fromLTWH(70, 40, 940, 230),
    largest: 68,
    encoder: <String>['-crf', '21', '-preset', 'slow'],
  ),

  /// YouTube, from where Google Play shows it.
  wide(
    TargetPlatform.android,
    Size(1920, 1080),
    phone: Rect.fromLTWH(1210, 40, 500, 1000),
    words: Rect.fromLTWH(150, 290, 900, 500),
    largest: 96,
    encoder: <String>['-crf', '17', '-preset', 'slow'],
  ),

  /// Apple's size for an app preview on every iPhone without a home button.
  appStore(
    TargetPlatform.iOS,
    Size(886, 1920),
    phone: Rect.fromLTWH(53, 310, 780, 1560),
    words: Rect.fromLTWH(45, 40, 796, 230),
    largest: 62,
    // Apple asks for High Profile 4.0 at 10 to 12 Mbps. A screen that stands
    // still needs less.
    encoder: <String>[
      '-profile:v', 'high', '-level', '4.0', //
      '-b:v', '11M', '-maxrate', '12M', '-bufsize', '24M', '-preset', 'slow',
    ],
  );

  const _Cut(
    this.platform,
    this.size, {
    required this.phone,
    required this.words,
    required this.largest,
    required this.encoder,
  });

  final TargetPlatform platform;
  final Size size;
  final Rect phone;
  final Rect words;
  final double largest;
  final List<String> encoder;

  String file(String code) =>
      'tidymento_${switch (this) {
        chat => 'chat',
        wide => 'youtube',
        appStore => 'app_store',
      }}_${storeLanguages[code]}.mp4';
}

/// All films in one language. Each language has a file of its own, so that they
/// are made side by side.
void films(String code) {
  late final StoreCards cards;
  late final ui.Image scene;

  setUpAll(() async {
    await loadStoreFonts();
    cards = await StoreCards.draw(code);
    scene = await loadPicture('$storeFolder/look/first.png');
    Directory(_folder).createSync(recursive: true);
  });

  for (final platform in <TargetPlatform>[
    TargetPlatform.android,
    TargetPlatform.iOS,
  ]) {
    testWidgets('${platform.name.toLowerCase()} in $code', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      // Tests draw every shadow as a hard black edge.
      debugDisableShadows = false;
      try {
        await _film(tester, platform, code, cards, scene);
      } finally {
        debugDisableShadows = true;
        debugDefaultTargetPlatformOverride = null;
      }
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}

/// The story, once for each phone and language.
Future<void> _film(
  WidgetTester tester,
  TargetPlatform platform,
  String code,
  StoreCards cards,
  ui.Image scene,
) async {
  tester.view
    ..physicalSize = _app * _pixels
    ..devicePixelRatio = _pixels;
  addTearDown(tester.view.reset);
  final text = await AppText.delegate.load(Locale(code));
  final words = filmWords(code);
  final onIPhone = platform == TargetPlatform.iOS;

  // A phone that is cool and charged, or everything that moves would stand.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    PhoneTired.phone,
    (_) async => false,
  );
  await tester.pumpWidget(
    RepaintBoundary(
      key: _filmed,
      child: GalleryApp(
        engine: FilmGallery(cards, behavesLikeIPhone: onIPhone),
        store: StoreWithoutPrice(),
        locale: Locale(code),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final camera = _Camera(tester, code, <_Cut>[
    for (final cut in _Cut.values)
      if (cut.platform == platform) cut,
  ]);
  await tester.runAsync(camera.open);

  Finder button(String label) => find.widgetWithText(KitButton, label);
  final images = find.byType(ImageTile);

  camera.say(words['welcome']!);
  await camera.roll(1.3);
  await camera.tap(button(text.welcomeButton));

  camera.say(words['search']!);
  await camera.roll(2);

  // Said while it happens, so that nobody thinks a search is over in seconds.
  camera.say(words['skip']!);
  await camera.skip(
    until: () =>
        tester.widget<KitButton>(button(text.firstSee)).onPressed != null,
  );

  camera.say(words['ready']!);
  await camera.roll(1.2);
  await camera.tap(button(text.firstSee));

  camera.say(words['shelf']!);
  await camera.roll(1.6);
  await camera.hold(images.at(4));

  camera.say(words['why']!);
  await camera.roll(1.5);
  await camera.tap(
    find.descendant(
      of: find.byType(LargeView),
      matching: find.byType(CloseButton),
    ),
  );

  camera.say(words['untick']!);
  await camera.roll(0.6);
  await camera.tap(images.at(4));
  await camera.roll(0.5);
  await camera.tap(moveButton(text));

  camera.say(words['confirm']!);
  await camera.roll(1.9);
  await camera.tap(moveButton(text).last);

  camera.say(words['done']!);
  await camera.roll(1.3);
  // The first clean takes 51, and the rest waits on the shelf below Done.
  while (find
      .widgetWithText(TextButton, text.binTitle)
      .hitTestable()
      .evaluate()
      .isEmpty) {
    await camera.tap(find.byType(BackButton));
    await camera.roll(0.1);
  }
  await camera.tap(find.widgetWithText(TextButton, text.binTitle));

  if (onIPhone) {
    camera.say(words['binPhotos']!);
    await camera.roll(2.7);
  } else {
    camera.say(words['bin']!);
    await camera.roll(1.1);
    await camera.tap(button(text.binRestoreAll));
    await camera.roll(1.3);
  }

  await camera.end(scene, words['end']!);
  await tester.runAsync(camera.close);
  debugPrint('$code: ${camera.seconds.toStringAsFixed(1)} seconds');
  // Apple takes 15 to 30 seconds. Shorter is watched to the end.
  expect(camera.seconds, inInclusiveRange(20, 25));

  // The search still runs. Without this its timers outlive the test.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 5));
}

/// Pumps the app by one frame at a time and hands every frame to ffmpeg.
class _Camera {
  _Camera(this._tester, this._code, this._cuts);

  static const Duration _frame = Duration(
    microseconds: Duration.microsecondsPerSecond ~/ _framesPerSecond,
  );

  /// How long words take to change, in frames.
  static const int _change = 6;

  final WidgetTester _tester;
  final String _code;
  final List<_Cut> _cuts;
  final Map<_Cut, Process> _encoders = <_Cut, Process>{};
  final Map<(_Cut, String), ui.Image> _captions = <(_Cut, String), ui.Image>{};

  final Map<_Cut, ui.Image> _grounds = <_Cut, ui.Image>{};

  int _count = 0;
  double get seconds => _count / _framesPerSecond;

  ui.Image? _shot;

  String _words = '';
  String _wordsBefore = '';
  int _wordsAge = 0;

  /// The finger, in the app's own measure, and how much of it there is.
  Offset _finger = Offset.zero;
  double _fingerThere = 0;
  double _fingerPress = 0;

  /// How far the app is covered while time is skipped.
  double _veil = 0;

  Future<void> open() async {
    for (final cut in _cuts) {
      final encoder = await Process.start('ffmpeg', <String>[
        '-y', '-loglevel', 'error', //
        '-f', 'rawvideo', '-pix_fmt', 'rgba',
        '-s', '${cut.size.width.round()}x${cut.size.height.round()}',
        '-r', '$_framesPerSecond', '-i', '-',
        // Silence, because Apple asks for a stereo track.
        if (cut == _Cut.appStore) ...<String>[
          '-f', 'lavfi', '-i', 'anullsrc=r=48000:cl=stereo', //
          '-shortest', '-c:a', 'aac', '-b:a', '256k',
        ],
        '-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p',
        '-colorspace', 'bt709', '-color_primaries', 'bt709',
        '-color_trc', 'bt709', '-color_range', 'tv',
        '-c:v', 'libx264', ...cut.encoder,
        '-movflags', '+faststart', '$_folder/${cut.file(_code)}',
      ]);
      // Read as it comes, or ffmpeg would wait for a full pipe.
      encoder.stderr.listen(stderr.add);
      encoder.stdout.listen(stdout.add);
      _encoders[cut] = encoder;
    }
  }

  Future<void> close() async {
    for (final MapEntry(key: cut, value: encoder) in _encoders.entries) {
      await encoder.stdin.close();
      expect(await encoder.exitCode, 0, reason: cut.file(_code));
    }
  }

  void say(String words) {
    _wordsBefore = _words;
    _words = words;
    _wordsAge = 0;
  }

  Future<void> roll(double seconds) async {
    for (var i = 0; i < (seconds * _framesPerSecond).round(); i++) {
      await _tester.pump(_frame);
      await _shoot();
    }
  }

  /// A finger comes, presses, and leaves again.
  Future<void> tap(Finder target) => _touch(target, frames: 4);

  Future<void> hold(Finder target) => _touch(target, frames: 20);

  Future<void> _touch(Finder target, {required int frames}) async {
    // Fails when the target is not in sight, because nobody could tap it.
    _finger = _tester.getCenter(target.hitTestable());
    for (var i = 1; i <= 8; i++) {
      _fingerThere = i / 8;
      await roll(1 / _framesPerSecond);
    }
    final gesture = await _tester.startGesture(_finger);
    for (var i = 1; i <= frames; i++) {
      _fingerPress = min(1, i / 3);
      await roll(1 / _framesPerSecond);
    }
    await gesture.up();
    for (var i = 3; i >= 0; i--) {
      _fingerThere = i / 4;
      _fingerPress = i / 4;
      await roll(1 / _framesPerSecond);
    }
  }

  /// Covers the app, lets it work unseen, and shows it again.
  Future<void> skip({required bool Function() until}) async {
    for (var i = 1; i <= 8; i++) {
      _veil = i / 8;
      await roll(1 / _framesPerSecond);
    }
    var waited = 0;
    while (!until()) {
      expect(waited++, lessThan(600), reason: 'Nothing came to an end');
      await _tester.pump(const Duration(milliseconds: 500));
      // Pictures are decoded outside the test's own clock.
      await _tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    for (var i = 0; i < (1.2 * _framesPerSecond).round(); i++) {
      await _shoot(again: true);
    }
    for (var i = 7; i >= 0; i--) {
      _veil = i / 8;
      await roll(1 / _framesPerSecond);
    }
  }

  /// The camera, the name and the address.
  Future<void> end(ui.Image scene, String small) async {
    final cards = <_Cut, ui.Image>{
      for (final cut in _cuts)
        cut: StoreCards.paint(
          cut.size,
          (canvas, size) => _endCard(canvas, cut, scene, _code, small),
        ),
    };
    const frames = 2.1 * _framesPerSecond;
    for (var i = 1; i <= frames; i++) {
      await _shoot(again: true, end: cards, endThere: min(1, i / 10));
    }
  }

  Future<void> _shoot({
    bool again = false,
    Map<_Cut, ui.Image>? end,
    double endThere = 0,
  }) async {
    final page = _tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_filmed),
    );
    await _tester.runAsync(() async {
      if (!again || _shot == null) {
        _shot?.dispose();
        _shot = await page.toImage(pixelRatio: _pixels);
      }
      for (final cut in _cuts) {
        final frame = StoreCards.paint(cut.size, (canvas, size) {
          if (endThere < 1) _draw(canvas, cut);
          if (end != null) {
            canvas.drawImage(end[cut]!, Offset.zero, _fade(endThere));
          }
        });
        final bytes = await frame.toByteData();
        frame.dispose();
        final encoder = _encoders[cut]!;
        encoder.stdin.add(bytes!.buffer.asUint8List());
        await encoder.stdin.flush();
      }
    });
    _wordsAge++;
    _count++;
  }

  static Paint _fade(double there) => Paint()
    ..color = Color.fromRGBO(0, 0, 0, there)
    ..filterQuality = FilterQuality.medium;

  void _draw(Canvas canvas, _Cut cut) {
    canvas.drawImage(
      _grounds[cut] ??= StoreCards.paint(
        cut.size,
        (canvas, size) => _ground(canvas, cut),
      ),
      Offset.zero,
      Paint(),
    );
    _drawWords(canvas, cut);

    final place = cut.phone;
    final scale = place.width / _app.width;
    final shot = _shot!;
    canvas
      ..save()
      ..translate(place.left, place.top)
      ..clipRRect(
        RRect.fromRectAndRadius(
          Offset.zero & place.size,
          Radius.circular(_corner * scale),
        ),
      )
      ..drawImageRect(
        shot,
        Offset.zero & Size(shot.width.toDouble(), shot.height.toDouble()),
        Offset.zero & place.size,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..scale(scale);
    if (_veil > 0) _drawVeil(canvas);
    if (_fingerThere > 0) _drawFinger(canvas);
    canvas.restore();
  }

  void _drawWords(Canvas canvas, _Cut cut) {
    void draw(String words, double there) {
      if (words.isEmpty || there <= 0) return;
      final picture = _captions[(cut, words)] ??= StoreCards.paint(
        cut.words.size,
        (canvas, size) => writeInBox(
          canvas,
          words,
          Offset.zero & size,
          largest: cut.largest,
          color: storeInk,
          weight: FontWeight.w800,
          align: cut == _Cut.wide ? TextAlign.left : TextAlign.center,
        ),
      );
      canvas.drawImage(picture, cut.words.topLeft, _fade(there));
    }

    // One after the other, or they would be read on top of each other.
    draw(_wordsBefore, 1 - _wordsAge / _change);
    draw(_words, min(1, (_wordsAge - _change) / _change));
  }

  /// Two arrows, as on a remote control.
  void _drawVeil(Canvas canvas) {
    canvas.drawRect(
      Offset.zero & _app,
      Paint()..color = _colors.primarySoft.withValues(alpha: 0.88 * _veil),
    );
    final paint = Paint()
      ..color = _colors.primary.withValues(alpha: _veil)
      ..style = PaintingStyle.fill;
    final middle = _app.center(Offset.zero);
    for (final x in const <double>[-34, 4]) {
      canvas.drawPath(
        Path()
          ..moveTo(middle.dx + x, middle.dy - 26)
          ..lineTo(middle.dx + x + 34, middle.dy)
          ..lineTo(middle.dx + x, middle.dy + 26)
          ..close(),
        paint,
      );
    }
  }

  void _drawFinger(Canvas canvas) {
    final radius = 26 - 7 * _fingerPress;
    canvas
      ..drawCircle(
        _finger,
        radius,
        Paint()
          ..color = _colors.accent.withValues(
            alpha: (0.3 + 0.25 * _fingerPress) * _fingerThere,
          ),
      )
      ..drawCircle(
        _finger,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xFFFFFFFF)
              .withValues(alpha: 0.95 * _fingerThere),
      );
  }
}

/// The gold behind the phone, with the phone's shadow on it.
void _ground(Canvas canvas, _Cut cut) {
  paintGold(canvas, cut.size);
  final width = cut.phone.width;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      cut.phone.shift(Offset(0, width * 0.02)),
      Radius.circular(_corner * width / _app.width),
    ),
    Paint()
      ..color = storeShade
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.025),
  );
}

void _endCard(
  Canvas canvas,
  _Cut cut,
  ui.Image scene,
  String code,
  String small,
) {
  final size = cut.size;
  paintGold(canvas, size);
  final wide = size.width > size.height;
  final across = wide ? 760.0 : size.width * 1.05;
  final top = wide ? 40.0 : 300.0;
  paintScene(canvas, scene, Offset((size.width - across) / 2, top), across);

  void line(
    String words,
    double y,
    double height,
    double largest, {
    FontWeight? weight,
  }) => writeInBox(
    canvas,
    words,
    Rect.fromLTWH(size.width * 0.07, y, size.width * 0.86, height),
    largest: largest,
    color: storeInk,
    weight: weight,
  );
  final below = top + across * scene.height / scene.width;
  line(
    code == 'en' ? Brand.name : Brand.nameHindi,
    below + 10,
    170,
    118,
    weight: FontWeight.w800,
  );
  line(
    pictureWords(code)['feature']!.caption,
    below + 185,
    wide ? 70 : 130,
    50,
  );
  // Apple wants a preview to stay within the app.
  if (cut != _Cut.appStore) {
    line(
      Uri.parse(Brand.siteUrl).host,
      below + (wide ? 265 : 335),
      90,
      62,
      weight: FontWeight.w800,
    );
  }
  line(small, size.height - (wide ? 110 : 260), wide ? 80 : 170, 34);
}
