import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// The pretend gallery, with pictures drawn for the stores. Nobody is on them,
/// and there is no real document and no religious sign.
class StoreGallery extends FakeEngine {
  StoreGallery(
    this._cards, {
    required super.startAccess,
    required super.behavesLikeIPhone,
    super.count = 700,
    super.tick = Duration.zero,
  }) : _count = count;

  final StoreCards _cards;
  final int _count;
  final Map<String, Finding> _known = <String, Finding>{};

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async {
    if (id.split('-') case ['fake', 'alike', final group, final shot]) {
      return _cards.shot(int.parse(group), int.parse(shot));
    }
    if (!_known.containsKey(id)) {
      for (final shelf in Shelf.values) {
        for (final finding in await findings(shelf, limit: _count)) {
          _known[finding.item.id] = finding;
        }
      }
    }
    final finding = _known[id];
    return finding == null ? null : _cards.of(finding);
  }

  /// Without the newest group, which has only two shots and leaves half of the
  /// picture for the stores empty.
  @override
  Future<List<AlikeGroup>> alikePhotos({int offset = 0, int limit = 60}) =>
      super.alikePhotos(offset: offset + 1, limit: limit);
}

typedef CardDrawing = void Function(Canvas canvas, Size size);

/// All pictures, drawn once.
class StoreCards {
  StoreCards._(this._pictures, this._shots);

  final Map<(Shelf, int, int), Uint8List> _pictures;

  /// The person's own photos: several shots of each scene, the sharpest first.
  final List<List<Uint8List>> _shots;

  static const double _width = 540;

  /// The cards for the pictures in [language].
  static Future<StoreCards> draw(String language) async {
    final pictures = <(Shelf, int, int), Uint8List>{};
    for (final MapEntry(key: shelf, value: kinds) in _kindsIn(
      language,
    ).entries) {
      for (final (i, kind) in kinds.indexed) {
        // The heights that the pretend engine gives its images.
        for (var height = 1080; height <= 1920; height += 210) {
          final image = paint(Size(_width, _width * height / 1080), kind);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          pictures[(shelf, i, height)] = bytes!.buffer.asUint8List();
        }
      }
    }
    final shots = <List<Uint8List>>[
      for (final scene in <CardDrawing>[_boat, _cat, _flowerPot, _hills])
        <Uint8List>[
          for (final shake in _shakes)
            (await paint(
              // As the pretend engine's photos, 4,000 by 3,000.
              const Size(1080, 810),
              _shaken(scene, shake),
            ).toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List(),
        ],
    ];
    return StoreCards._(pictures, shots);
  }

  Uint8List shot(int group, int shot) =>
      _shots[group % _shots.length][shot % _shakes.length];

  Uint8List of(Finding finding) {
    final shelf = finding.shelf;
    final number = int.parse(finding.item.id.split('-').last);
    return _pictures[(shelf, _pick(shelf, number), finding.item.height)]!;
  }

  static int _pick(Shelf shelf, int number) {
    final kinds = _numberOfKinds[shelf]!;
    // Mixed, or the few images on this shelf would mostly be the same two.
    return shelf == Shelf.protected
        ? Random(number).nextInt(kinds)
        : number % kinds;
  }

  static ui.Image paint(Size size, CardDrawing draw) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..clipRect(Offset.zero & size);
    draw(canvas, size);
    return recorder.endRecording().toImageSync(
      size.width.round(),
      size.height.round(),
    );
  }

  static final Map<Shelf, int> _numberOfKinds = _kindsIn('en')
      .map((shelf, kinds) => MapEntry(shelf, kinds.length));

  static Map<Shelf, List<CardDrawing>> _kindsIn(
    String language,
  ) => <Shelf, List<CardDrawing>>{
    Shelf.goodMorning: <CardDrawing>[
      _card('Good\nMorning', 0xFFFFE8A3, 0xFFF6B26B, _sun),
      _card(_in(language, 'सुप्रभात'), 0xFFD7F0F7, 0xFF8ECAE6, _flowers),
      _card(
        _in(language, 'शुभ\nरात्रि'),
        0xFF16324F,
        0xFF3E5C76,
        _moon,
        light: true,
      ),
      _card('Good\nMorning', 0xFFE4F2D5, 0xFFA9CF8E, _cup),
      _card('सुप्रभात', 0xFFFFD9C7, 0xFFF08A5D, _sun),
      _card('Good\nNight', 0xFF2B2D5B, 0xFF5B6C9E, _moon, light: true),
      _card('Have a\nnice day', 0xFFFDE2EC, 0xFFF3A6C0, _flowers),
    ],
    Shelf.copies: <CardDrawing>[
      _card('Good\nMorning', 0xFFD7F0F7, 0xFF8ECAE6, _cup),
      _card('शुभ\nदिन', 0xFFFFE8A3, 0xFFF3C35B, _flowers),
    ],
    Shelf.festivals: <CardDrawing>[
      _card('Happy\nNew Year', 0xFF16324F, 0xFF0B5570, _confetti, light: true),
      _card(
        _in(language, 'नया साल\nमुबारक'),
        0xFFFFD9C7,
        0xFFF08A5D,
        _confetti,
      ),
      _card('Happy\nHoli', 0xFFFDE2EC, 0xFFC7E9F1, _confetti),
      _card('शुभ\nदीपावली', 0xFF5A1E3A, 0xFF9C3B52, _confetti, light: true),
      _card('Eid\nMubarak', 0xFFD9F0E3, 0xFF7DBF9E, _confetti),
    ],
    Shelf.birthdays: <CardDrawing>[
      _card('Happy\nBirthday', 0xFFF9D5E5, 0xFFF4A9C4, _balloons),
      _card(
        _in(language, 'जन्मदिन\nमुबारक'),
        0xFFFFE8A3,
        0xFFF6C177,
        _balloons,
      ),
      _card('Happy\nAnniversary', 0xFFD7F0F7, 0xFFA5D3E5, _balloons),
    ],
    Shelf.quotes: <CardDrawing>[
      _card(_in(language, 'आज का\nसुविचार'), 0xFFF1E9DC, 0xFFDCC7A8, _lines),
      _card('Thought\nof the day', 0xFFE4ECEF, 0xFFB4C7CF, _lines),
      _card(
        _in(language, 'दो पल\nकी शायरी'),
        0xFF3A2E4F,
        0xFF6B4B66,
        _lines,
        light: true,
      ),
    ],
    Shelf.devotional: <CardDrawing>[
      _card('शुभ\nआशीर्वाद', 0xFFFFF0D6, 0xFFF3C98B, _flowers),
      _card('Blessings', 0xFFE6F3EA, 0xFFA8D0B5, _flowers),
      _card('आशीर्वाद', 0xFFFDE2EC, 0xFFEBB3C4, _flowers),
    ],
    Shelf.notSure: <CardDrawing>[
      _card('Family\nlunch\nSunday', 0xFFE6EEF1, 0xFFA9C4CE, _balloons),
      _card('Thank\nyou', 0xFFFFF0D6, 0xFFEBC27F, _flowers),
      _card(_in(language, 'बधाई\nहो'), 0xFFE4F2D5, 0xFFA9CF8E, _confetti),
    ],
    Shelf.protected: <CardDrawing>[
      _hills,
      _paper,
      _sea,
      _ticket,
      _bill,
      _garden,
    ],
  };
}

/// What Marathi cards say instead. The other words are the same in both.
const Map<String, String> _marathi = <String, String>{
  'शुभ\nरात्रि': 'शुभ\nरात्री',
  'नया साल\nमुबारक': 'नवीन वर्षाच्या\nशुभेच्छा',
  'जन्मदिन\nमुबारक': 'वाढदिवसाच्या\nशुभेच्छा',
  'आज का\nसुविचार': 'आजचा\nसुविचार',
  'दो पल\nकी शायरी': 'मराठी\nशायरी',
  'बधाई\nहो': 'मनःपूर्वक\nअभिनंदन',
  'सुप्रभात': 'शुभ\nसकाळ',
};

String _in(String language, String words) =>
    language == 'mr' ? _marathi[words]! : words;

const Color _ink = Color(0xFF10262E);

/// A greeting card: two colours, a small drawing above, and words below it.
CardDrawing _card(
  String words,
  int top,
  int bottom,
  CardDrawing art, {
  bool light = false,
}) => (canvas, size) {
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, size.height),
        <Color>[Color(top), Color(bottom)],
      ),
  );
  // The grid cuts a square from the middle, so everything stays inside it.
  final side = size.width;
  canvas
    ..save()
    ..translate(0, (size.height - side) / 2);
  // Smaller, and with the words higher up, because the app puts a magnifier in
  // the lower corner of each image.
  if (art == _confetti) {
    art(canvas, Size.square(side));
  } else {
    canvas
      ..save()
      ..translate(side * 0.06, 0)
      ..scale(0.88);
    art(canvas, Size.square(side));
    canvas.restore();
  }
  final longest = words.split('\n').map((line) => line.length).reduce(max);
  _write(
    canvas,
    words,
    Rect.fromLTRB(side * 0.06, side * 0.38, side * 0.94, side * 0.8),
    size: side * (longest > 9 ? 0.13 : 0.155),
    color: light ? const Color(0xFFFFFFFF) : _ink,
  );
  canvas.restore();
};

/// Words in the middle of [box].
void _write(
  Canvas canvas,
  String words,
  Rect box, {
  required double size,
  required Color color,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: words,
      style: KitType.title.copyWith(fontSize: size, color: color, height: 1.2),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(minWidth: box.width, maxWidth: box.width);
  painter.paint(canvas, Offset(box.left, box.center.dy - painter.height / 2));
}

Paint _fill(int color) => Paint()..color = Color(color);

void _sun(Canvas canvas, Size size) {
  final middle = Offset(size.width / 2, size.height * 0.27);
  final ray = Paint()
    ..color = const Color(0xFFE9862E)
    ..strokeWidth = size.width * 0.018
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 12; i++) {
    final way = Offset.fromDirection(i * pi / 6);
    canvas.drawLine(
      middle + way * size.width * 0.14,
      middle + way * size.width * 0.18,
      ray,
    );
  }
  canvas.drawCircle(middle, size.width * 0.11, _fill(0xFFFFC531));
}

void _moon(Canvas canvas, Size size) {
  final middle = Offset(size.width / 2, size.height * 0.26);
  // Full, because a crescent is also a religious sign.
  canvas.drawCircle(middle, size.width * 0.115, _fill(0xFFFFE8A3));
  for (final (x, y, r) in const <(double, double, double)>[
    (-0.04, -0.03, 0.024),
    (0.045, 0.01, 0.032),
    (-0.02, 0.055, 0.018),
  ]) {
    canvas.drawCircle(
      middle + Offset(size.width * x, size.width * y),
      size.width * r,
      _fill(0xFFF0D07C),
    );
  }
  // Clouds and not stars, so that it is only a night sky.
  final cloud = _fill(0x55FFFFFF);
  for (final (x, y) in const <(double, double)>[(0.2, 0.2), (0.78, 0.34)]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * x, size.height * y),
          width: size.width * 0.2,
          height: size.width * 0.05,
        ),
        const Radius.circular(40),
      ),
      cloud,
    );
  }
}

void _flowers(Canvas canvas, Size size) {
  for (final (x, y, r, color) in const <(double, double, double, int)>[
    (0.5, 0.25, 0.075, 0xFFF0386B),
    (0.28, 0.29, 0.055, 0xFFFFFFFF),
    (0.72, 0.29, 0.055, 0xFFFFFFFF),
  ]) {
    final middle = Offset(size.width * x, size.height * y);
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(
        middle + Offset.fromDirection(i * pi / 3, size.width * r),
        size.width * r * 0.6,
        _fill(color),
      );
    }
    canvas.drawCircle(middle, size.width * r * 0.62, _fill(0xFFFFC531));
  }
}

void _cup(Canvas canvas, Size size) {
  final w = size.width;
  final cup = Rect.fromCenter(
    center: Offset(w * 0.48, w * 0.3),
    width: w * 0.26,
    height: w * 0.18,
  );
  canvas
    ..drawCircle(
      cup.centerRight,
      w * 0.055,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..color = const Color(0xFFB3154F),
    )
    ..drawRRect(
      RRect.fromRectAndCorners(
        cup,
        bottomLeft: const Radius.circular(50),
        bottomRight: const Radius.circular(50),
      ),
      _fill(0xFFB3154F),
    );
  final steam = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w * 0.014
    ..color = const Color(0xCCFFFFFF);
  for (final x in const <double>[0.42, 0.48, 0.54]) {
    canvas.drawPath(
      Path()
        ..moveTo(w * x, w * 0.18)
        ..quadraticBezierTo(w * (x + 0.03), w * 0.15, w * x, w * 0.12)
        ..quadraticBezierTo(w * (x - 0.03), w * 0.09, w * x, w * 0.06),
      steam,
    );
  }
}

void _balloons(Canvas canvas, Size size) {
  final w = size.width;
  final thread = Paint()
    ..color = const Color(0x8810262E)
    ..strokeWidth = w * 0.006;
  for (final (x, y, color) in const <(double, double, int)>[
    (0.34, 0.22, 0xFF219EBC),
    (0.66, 0.22, 0xFFFFC531),
    (0.5, 0.17, 0xFFF0386B),
  ]) {
    final middle = Offset(w * x, w * y);
    canvas
      ..drawLine(middle, Offset(w * 0.5, w * 0.42), thread)
      ..drawOval(
        Rect.fromCenter(center: middle, width: w * 0.16, height: w * 0.2),
        _fill(color),
      );
  }
}

void _confetti(Canvas canvas, Size size) {
  final random = Random(4);
  const colors = <int>[0xFFF0386B, 0xFFFFC531, 0xFF219EBC, 0xFFFFFFFF];
  for (var i = 0; i < 46; i++) {
    final at = Offset(
      size.width * random.nextDouble(),
      size.height * 0.4 * random.nextDouble(),
    );
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(random.nextDouble() * pi)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.width * 0.045,
            height: size.width * 0.022,
          ),
          const Radius.circular(4),
        ),
        _fill(colors[i % colors.length]),
      )
      ..restore();
  }
}

void _lines(Canvas canvas, Size size) {
  final w = size.width;
  final line = Paint()
    ..color = const Color(0xFFD99A2B)
    ..strokeWidth = w * 0.012;
  canvas
    ..drawLine(Offset(w * 0.36, w * 0.3), Offset(w * 0.64, w * 0.3), line)
    ..drawCircle(Offset(w * 0.5, w * 0.3), w * 0.028, _fill(0xFFD99A2B));
}

void _hills(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  canvas
    ..drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), const <Color>[
          Color(0xFF7CC4E4),
          Color(0xFFE9F6FA),
        ]),
    )
    ..drawCircle(Offset(w * 0.72, h * 0.27), w * 0.08, _fill(0xFFFFF3C4))
    ..drawPath(
      Path()
        ..moveTo(0, h * 0.62)
        ..lineTo(w * 0.3, h * 0.36)
        ..lineTo(w * 0.55, h * 0.6)
        ..lineTo(w * 0.78, h * 0.42)
        ..lineTo(w, h * 0.6)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      _fill(0xFF5F8CA3),
    )
    ..drawPath(
      Path()
        ..moveTo(0, h * 0.72)
        ..quadraticBezierTo(w * 0.35, h * 0.55, w * 0.65, h * 0.72)
        ..quadraticBezierTo(w * 0.85, h * 0.8, w, h * 0.7)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      _fill(0xFF4F8A5B),
    );
}

void _sea(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  canvas
    ..drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h * 0.6),
          const <Color>[Color(0xFFF7B787), Color(0xFFFDE7C8)],
        ),
    )
    ..drawCircle(Offset(w * 0.4, h * 0.52), w * 0.12, _fill(0xFFFF8F5A))
    ..drawRect(Rect.fromLTRB(0, h * 0.54, w, h * 0.8), _fill(0xFF2F7E96))
    ..drawRect(Rect.fromLTRB(0, h * 0.8, w, h), _fill(0xFFE3C99A));
}

void _garden(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  canvas
    ..drawRect(Offset.zero & size, _fill(0xFFCFE6EF))
    ..drawRect(Rect.fromLTRB(0, h * 0.66, w, h), _fill(0xFF7FAE6B))
    ..drawRect(
      Rect.fromLTRB(w * 0.46, h * 0.5, w * 0.54, h * 0.76),
      _fill(0xFF7A5236),
    );
  for (final (x, y) in const <(double, double)>[
    (0.5, 0.34),
    (0.36, 0.44),
    (0.64, 0.44),
  ]) {
    canvas.drawCircle(Offset(w * x, h * y), w * 0.17, _fill(0xFF3F7D4E));
  }
}

/// How a hand moves between two shots: to the side, up, turned, and how blurred
/// the photo gets.
typedef _Shake = ({double x, double y, double turn, double blur});

const List<_Shake> _shakes = <_Shake>[
  (x: 0, y: 0, turn: 0, blur: 0),
  (x: 0.05, y: 0.02, turn: 0.03, blur: 14),
  (x: -0.05, y: 0.04, turn: -0.04, blur: 20),
  (x: 0.03, y: -0.04, turn: 0.05, blur: 16),
  (x: -0.03, y: -0.02, turn: -0.02, blur: 22),
];

CardDrawing _shaken(CardDrawing scene, _Shake shake) => (canvas, size) {
  canvas
    ..saveLayer(
      null,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: shake.blur,
          sigmaY: shake.blur * 0.4,
          tileMode: TileMode.clamp,
        ),
    )
    ..translate(size.width * (0.5 + shake.x), size.height * (0.5 + shake.y))
    ..rotate(shake.turn)
    // Larger, so that no edge of the drawing comes into sight.
    ..scale(shake.blur == 0 ? 1 : 1.2)
    ..translate(-size.width / 2, -size.height / 2);
  scene(canvas, size);
  canvas.restore();
};

/// A sailing boat on the sea in the evening.
void _boat(Canvas canvas, Size size) {
  _sea(canvas, size);
  final w = size.width;
  final h = size.height;
  canvas
    ..drawPath(
      Path()
        ..moveTo(w * 0.56, h * 0.2)
        ..lineTo(w * 0.56, h * 0.6)
        ..lineTo(w * 0.72, h * 0.6)
        ..close(),
      _fill(0xFFFFFFFF),
    )
    ..drawPath(
      Path()
        ..moveTo(w * 0.54, h * 0.27)
        ..lineTo(w * 0.54, h * 0.6)
        ..lineTo(w * 0.43, h * 0.6)
        ..close(),
      _fill(0xFFF0386B),
    )
    ..drawPath(
      Path()
        ..moveTo(w * 0.4, h * 0.63)
        ..lineTo(w * 0.74, h * 0.63)
        ..lineTo(w * 0.68, h * 0.72)
        ..lineTo(w * 0.46, h * 0.72)
        ..close(),
      _fill(0xFF7A3E22),
    );
}

/// A cat that sits by a window.
void _cat(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  final fur = _fill(0xFFE58A3C);
  final stripe = Paint()
    ..color = const Color(0xFFB9622A)
    ..strokeWidth = w * 0.012
    ..strokeCap = StrokeCap.round;
  canvas
    ..drawRect(Offset.zero & size, _fill(0xFFF4E3C8))
    ..drawRect(
      Rect.fromLTRB(w * 0.1, h * 0.06, w * 0.9, h * 0.72),
      _fill(0xFFFFFFFF),
    )
    ..drawRect(
      Rect.fromLTRB(w * 0.13, h * 0.1, w * 0.485, h * 0.7),
      _fill(0xFFA9DBEE),
    )
    ..drawRect(
      Rect.fromLTRB(w * 0.515, h * 0.1, w * 0.87, h * 0.7),
      _fill(0xFFA9DBEE),
    )
    ..drawRect(Rect.fromLTRB(0, h * 0.82, w, h), _fill(0xFFB98352))
    // The tail, the body, and the head with its ears.
    ..drawPath(
      Path()
        ..moveTo(w * 0.58, h * 0.79)
        ..quadraticBezierTo(w * 0.78, h * 0.84, w * 0.76, h * 0.6),
      Paint()
        ..color = fur.color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.045,
    )
    ..drawOval(Rect.fromLTRB(w * 0.36, h * 0.42, w * 0.64, h * 0.86), fur);
  for (final side in const <double>[-1, 1]) {
    canvas.drawPath(
      Path()
        ..moveTo(w * (0.5 + side * 0.11), h * 0.33)
        ..lineTo(w * (0.5 + side * 0.105), h * 0.14)
        ..lineTo(w * (0.5 + side * 0.02), h * 0.25)
        ..close(),
      fur,
    );
  }
  canvas
    ..drawCircle(Offset(w * 0.5, h * 0.36), w * 0.12, fur)
    ..drawOval(
      Rect.fromLTRB(w * 0.44, h * 0.56, w * 0.56, h * 0.85),
      _fill(0xFFFBE9D3),
    );
  for (final x in const <double>[0.465, 0.5, 0.535]) {
    canvas.drawLine(Offset(w * x, h * 0.22), Offset(w * x, h * 0.27), stripe);
  }
  for (final x in const <double>[0.455, 0.545]) {
    canvas
      ..drawCircle(Offset(w * x, h * 0.35), w * 0.02, _fill(0xFFFFFFFF))
      ..drawCircle(Offset(w * x, h * 0.35), w * 0.012, _fill(0xFF10262E));
  }
  canvas.drawCircle(Offset(w * 0.5, h * 0.41), w * 0.011, _fill(0xFFB3154F));
}

/// Marigolds in a pot.
void _flowerPot(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  final stem = Paint()
    ..color = const Color(0xFF3F7D4E)
    ..strokeWidth = w * 0.014;
  canvas
    ..drawRect(Offset.zero & size, _fill(0xFFD9ECDD))
    ..drawRect(Rect.fromLTRB(0, h * 0.8, w, h), _fill(0xFFC9A27A));
  for (final (x, y, r) in const <(double, double, double)>[
    (0.34, 0.33, 0.085),
    (0.66, 0.31, 0.085),
    (0.5, 0.2, 0.1),
  ]) {
    final middle = Offset(w * x, h * y);
    canvas.drawLine(middle, Offset(w * 0.5, h * 0.64), stem);
    for (final (ring, color) in const <(double, int)>[
      (1, 0xFFF08A1D),
      (0.68, 0xFFFFA62B),
      (0.36, 0xFFFFC531),
    ]) {
      for (var i = 0; i < 12; i++) {
        canvas.drawCircle(
          middle + Offset.fromDirection(i * pi / 6, w * r * ring * 0.75),
          w * r * 0.27,
          _fill(color),
        );
      }
    }
  }
  canvas.drawPath(
    Path()
      ..moveTo(w * 0.36, h * 0.6)
      ..lineTo(w * 0.64, h * 0.6)
      ..lineTo(w * 0.59, h * 0.88)
      ..lineTo(w * 0.41, h * 0.88)
      ..close(),
    _fill(0xFFB5532F),
  );
}

/// A sheet of paper with grey bars in place of words.
void _sheet(Canvas canvas, Size size, String title, List<double> bars) {
  final w = size.width;
  canvas
    ..drawRect(Offset.zero & size, _fill(0xFF8FA3AB))
    ..save()
    ..translate(0, (size.height - w) / 2)
    ..drawRect(
      Rect.fromLTRB(w * 0.17, w * 0.08, w * 0.83, w * 0.92),
      _fill(0xFFFFFFFF),
    );
  _write(
    canvas,
    title,
    Rect.fromLTRB(w * 0.2, w * 0.12, w * 0.8, w * 0.28),
    size: w * 0.095,
    color: _ink,
  );
  for (final (i, length) in bars.indexed) {
    final y = w * (0.36 + i * 0.085);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, y, w * 0.52 * length, w * 0.028),
      _fill(0xFFB9C6CC),
    );
  }
  canvas.restore();
}

void _paper(Canvas canvas, Size size) =>
    _sheet(canvas, size, 'Certificate', const <double>[1, 0.9, 1, 0.7, 0.4]);

void _bill(Canvas canvas, Size size) =>
    _sheet(canvas, size, 'Bill', const <double>[0.6, 1, 1, 1, 0.5, 0.8]);

void _ticket(Canvas canvas, Size size) {
  final w = size.width;
  canvas
    ..drawRect(Offset.zero & size, _fill(0xFFD5E3E8))
    ..save()
    ..translate(0, (size.height - w) / 2)
    ..drawRRect(
      RRect.fromLTRBR(
        w * 0.1,
        w * 0.28,
        w * 0.9,
        w * 0.72,
        const Radius.circular(24),
      ),
      _fill(0xFFFFFFFF),
    )
    ..drawRect(
      Rect.fromLTRB(w * 0.1, w * 0.33, w * 0.9, w * 0.4),
      _fill(0xFF0B5570),
    );
  _write(
    canvas,
    'Train ticket',
    Rect.fromLTRB(w * 0.12, w * 0.42, w * 0.88, w * 0.7),
    size: w * 0.1,
    color: _ink,
  );
  canvas.restore();
}

/// The price differs by country and may change, so no store picture and no film
/// shows one. The app then says "All 342 at once with Pro".
class StoreWithoutPrice extends FakeStore {
  @override
  Future<ProOffer?> offer() async => null;
}
