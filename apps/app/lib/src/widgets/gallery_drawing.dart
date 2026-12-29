import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

const double _gap = KitSpace.s;

/// The website's drawing: bright greeting cards fade, the person's own photos
/// stay. Welcome shows it.
///
/// Decoration only. The words on the cards belong to the picture, so they are
/// the same in every language, and screen readers skip them.
class GalleryDrawing extends StatelessWidget {
  const GalleryDrawing({super.key});

  static const int _columns = 4;
  static const double _side = 84;

  static const List<_Tile> _tiles = <_Tile>[
    _goodMorning,
    _kite,
    _birthday,
    _goodNight,
    _thought,
    _newYear,
    _sea,
    _suprabhat,
    _dog,
    _shubhRatri,
    _goodMorningRed,
    _tea,
  ];

  @override
  Widget build(BuildContext context) => _Played(
    size: const Size(_side * 4 + _gap * 3, _side * 3 + _gap * 2),
    draw: (canvas, t, background) {
      for (final (i, tile) in _tiles.indexed) {
        // The cards are seen in full colour first, then go one after another.
        final start = 0.25 + 0.15 * (i % 3);
        tile.paint(
          canvas,
          Offset(i % _columns * (_side + _gap), i ~/ _columns * (_side + _gap)),
          _side,
          background,
          gone: tile.isCard ? 0.84 * _part(t, start, start + 0.45) : 0,
        );
      }
    },
  );
}

/// The same gallery after the clean: the last cards leave, and the photos take
/// their room. Done shows it.
///
/// Its own size never changes, so nothing below it moves.
class PhotosStayDrawing extends StatelessWidget {
  const PhotosStayDrawing({super.key});

  /// Small enough that the card about Pro stays in sight below it.
  static const double _side = 52;
  static const int _photos = 4;
  static const double _width = _side * _photos + _gap * (_photos - 1);

  /// It never changes, so that the lens can take its place for a moment.
  static const Size size = Size(_width, _side);

  static const List<_Tile> _tiles = <_Tile>[
    _kite,
    _suprabhat,
    _sea,
    _birthday,
    _dog,
    _goodNight,
    _tea,
  ];

  @override
  Widget build(BuildContext context) => _Played(
    size: const Size(_width, _side),
    draw: (canvas, t, background) {
      final gone = _part(t, 0.15, 0.55);
      final closed = _part(t, 0.45, 1);
      // At first all tiles are the same size, at last only photos are left.
      final first = (_width - _gap * (_tiles.length - 1)) / _tiles.length;
      final photo = first + (_side - first) * closed;
      // A card and the gap after it.
      final room =
          (_width - _photos * photo - _gap * (_photos - 1)) /
          (_tiles.length - _photos);
      var x = 0.0;
      for (final tile in _tiles) {
        final side = tile.isCard ? first * (1 - closed) : photo;
        if (gone < 1 || !tile.isCard) {
          tile.paint(
            canvas,
            Offset(x, (_side - side) / 2),
            side,
            background,
            gone: tile.isCard ? gone : 0,
          );
        }
        x += tile.isCard ? room : side + _gap;
      }
    },
  );
}

/// How far the part of the movement from [from] to [to] has come at [t].
double _part(double t, double from, double to) =>
    KitMotion.curve.transform(((t - from) / (to - from)).clamp(0, 1));

typedef _Draw = void Function(Canvas canvas, double t, Color background);

/// Plays a drawing once, from 0 to 1. With less movement asked for, only its
/// end is shown. Nothing waits for it.
class _Played extends StatelessWidget {
  const _Played({required this.size, required this.draw});

  /// The largest it gets. On a narrow phone all of it is smaller.
  final Size size;
  final _Draw draw;

  @override
  Widget build(BuildContext context) {
    final background = KitColors.of(context).background;
    return ExcludeSemantics(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: size.width),
          child: AspectRatio(
            aspectRatio: size.aspectRatio,
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: KitMotion.of(context, KitMotion.arrive * 4),
                builder: (context, t, _) =>
                    CustomPaint(painter: _Painter(this, t, background)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  const _Painter(this.drawing, this.t, this.background);

  final _Played drawing;
  final double t;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / drawing.size.width);
    drawing.draw(canvas, t, background);
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.t != t || old.background != background;
}

/// One picture in the gallery: a greeting card or a photo.
class _Tile {
  const _Tile.card(this._words, this._paper, this._ink) : _photo = null;
  const _Tile.photo(this._photo)
    : _words = '',
      _paper = Colors.transparent,
      _ink = Colors.transparent;

  final String _words;
  final Color _paper;
  final Color _ink;

  /// Draws a photo on a square of 60 by 60, as on the website.
  final void Function(Canvas canvas)? _photo;

  bool get isCard => _photo == null;

  /// [gone] is how much of it has faded, from 0 to 1. The background is laid
  /// over it, which looks the same as see-through and is less work for the
  /// phone.
  void paint(
    Canvas canvas,
    Offset at,
    double side,
    Color background, {
    required double gone,
  }) {
    if (side <= 0) return;
    final edge = KitShape.picture.toRRect(at & Size.square(side));
    canvas
      ..save()
      ..clipRRect(edge)
      ..translate(at.dx, at.dy)
      ..scale(side / 60);
    final photo = _photo;
    if (photo != null) {
      photo(canvas);
    } else {
      final words = _laidOut[this] ??= _layOut();
      canvas.drawColor(_paper, BlendMode.srcOver);
      words.paint(
        canvas,
        Offset((60 - words.width) / 2, (60 - words.height) / 2),
      );
    }
    canvas.restore();
    if (gone > 0) {
      // A little larger, or a thin line of the card would be left around it.
      canvas.drawRRect(
        edge.inflate(1),
        Paint()..color = background.withValues(alpha: gone),
      );
    }
  }

  /// The words are the same in every frame, so they are laid out once.
  static final Map<_Tile, TextPainter> _laidOut = <_Tile, TextPainter>{};

  TextPainter _layOut() => TextPainter(
    text: TextSpan(
      text: _words,
      style: KitType.label.copyWith(fontSize: 10.5, height: 1.25, color: _ink),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout();
}

// The website's cards, in the website's colours.
const _yellow = Color(0xFFF7C843);
const _brown = Color(0xFF5B1D00);
const _night = Color(0xFF1F3F7A);
const _red = Color(0xFFD63A5E);
const _white = Color(0xFFFFFFFF);

const _goodMorning = _Tile.card('Good\nMorning', _yellow, _brown);
const _goodMorningRed = _Tile.card('Good\nMorning', _red, _white);
const _goodNight = _Tile.card('Good\nNight', _night, _white);
const _suprabhat = _Tile.card('सुप्रभात', _yellow, _brown);
const _shubhRatri = _Tile.card('शुभ\nरात्रि', _night, _white);
const _birthday = _Tile.card('जन्मदिन\nमुबारक', _red, _white);
const _thought = _Tile.card(
  'आज का\nसुविचार',
  Color(0xFFBFE5F5),
  Color(0xFF0E3A52),
);
const _newYear = _Tile.card(
  'Happy\nNew Year',
  Color(0xFFF3A6C0),
  Color(0xFF5A0F2C),
);

// The website's photos. No person is in any of them.
const _kite = _Tile.photo(_drawKite);
const _sea = _Tile.photo(_drawSea);
const _dog = _Tile.photo(_drawDog);
const _tea = _Tile.photo(_drawTea);

Paint _fill(int color) => Paint()..color = Color(color);

Paint _line(int color, double width) => Paint()
  ..color = Color(color)
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeWidth = width;

void _shape(Canvas canvas, int color, List<Offset> corners) =>
    canvas.drawPath(Path()..addPolygon(corners, true), _fill(color));

/// A kite above a roof.
void _drawKite(Canvas canvas) {
  canvas
    ..drawRect(const Rect.fromLTWH(0, 0, 60, 60), _fill(0xFF9CD3EE))
    ..drawRect(const Rect.fromLTWH(0, 46, 60, 14), _fill(0xFFC9836A))
    ..drawPath(
      Path()
        ..moveTo(38, 30)
        ..quadraticBezierTo(33, 42, 8, 46),
      _line(0xFF33434F, 1),
    );
  _shape(canvas, 0xFFD6264F, const <Offset>[
    Offset(38, 8),
    Offset(48, 18),
    Offset(38, 30),
    Offset(28, 18),
  ]);
}

/// A boat at sunset.
void _drawSea(Canvas canvas) {
  canvas
    ..drawRect(const Rect.fromLTWH(0, 0, 60, 60), _fill(0xFFF8D9C0))
    ..drawCircle(const Offset(42, 22), 7, _fill(0xFFE9634B))
    ..drawRect(const Rect.fromLTWH(0, 30, 60, 16), _fill(0xFF2C7391))
    ..drawPath(
      Path()
        ..moveTo(0, 44)
        ..quadraticBezierTo(30, 38, 60, 46)
        ..lineTo(60, 60)
        ..lineTo(0, 60)
        ..close(),
      _fill(0xFFE7C79B),
    );
  _shape(canvas, 0xFF17384A, const <Offset>[
    Offset(12, 33),
    Offset(30, 33),
    Offset(26, 38),
    Offset(16, 38),
  ]);
  _shape(canvas, 0xFFFFFFFF, const <Offset>[
    Offset(21, 16),
    Offset(21, 32),
    Offset(30, 32),
  ]);
}

void _drawDog(Canvas canvas) {
  canvas
    ..drawRect(const Rect.fromLTWH(0, 0, 60, 60), _fill(0xFFB9D8B0))
    ..drawPath(
      Path()
        ..moveTo(14, 60)
        ..quadraticBezierTo(14, 40, 30, 40)
        ..quadraticBezierTo(46, 40, 46, 60)
        ..close(),
      _fill(0xFFA9683C),
    )
    ..drawCircle(const Offset(30, 28), 13, _fill(0xFFC27F4C))
    ..drawPath(
      Path()
        ..moveTo(18, 17)
        ..quadraticBezierTo(10, 21, 13, 34)
        ..quadraticBezierTo(20, 31, 21, 20)
        ..close()
        ..moveTo(42, 17)
        ..quadraticBezierTo(50, 21, 47, 34)
        ..quadraticBezierTo(40, 31, 39, 20)
        ..close(),
      _fill(0xFF7D4826),
    )
    ..drawCircle(const Offset(25, 27), 1.8, _fill(0xFF222222))
    ..drawCircle(const Offset(35, 27), 1.8, _fill(0xFF222222))
    ..drawOval(
      Rect.fromCenter(center: const Offset(30, 33), width: 6, height: 4.4),
      _fill(0xFF222222),
    );
}

/// A glass of tea.
void _drawTea(Canvas canvas) {
  canvas
    ..drawRect(const Rect.fromLTWH(0, 0, 60, 60), _fill(0xFFE9DDD0))
    ..drawRect(const Rect.fromLTWH(0, 42, 60, 18), _fill(0xFF7A4A32));
  _shape(canvas, 0xFFC98048, const <Offset>[
    Offset(20, 22),
    Offset(40, 22),
    Offset(37, 46),
    Offset(23, 46),
  ]);
  _shape(canvas, 0x73FFFFFF, const <Offset>[
    Offset(20, 22),
    Offset(40, 22),
    Offset(39.4, 27),
    Offset(20.6, 27),
  ]);
  canvas.drawPath(
    Path()
      ..moveTo(26, 16)
      ..quadraticBezierTo(23, 12, 26, 8)
      ..moveTo(34, 16)
      ..quadraticBezierTo(31, 12, 34, 8),
    _line(0xFF9A8878, 2),
  );
}
