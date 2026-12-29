import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'still.dart';

/// The lens of our camera, which turns like the door of a washing machine
/// (C42). Little cards go in and tumble inside for a moment.
///
/// Decoration only: screen readers skip it, it takes no taps, and it stands
/// still when [KitStill] says so. Its size never changes, so nothing beside it
/// moves. While it rests and nothing is inside, it asks the phone for no frames.
class KitLens extends StatefulWidget {
  const KitLens({super.key, this.size = 36, this.speed = 0, this.fed = 0});

  final double size;

  /// Turns a second to reach. 0 rests, a negative number turns it back.
  final double speed;

  /// How many things went in so far. Only the growth counts.
  final int fed;

  /// At most this many go in a second, each standing for many, so that a fast
  /// phone does not make it busy.
  static const int mostASecond = 5;

  /// How long one stays inside.
  static const Duration stay = Duration(milliseconds: 1400);

  @override
  State<KitLens> createState() => _KitLensState();
}

/// One little card inside.
class _Inside {
  _Inside(this.colour, this.angle, this.reach);

  final Color colour;
  final double angle;

  /// Where it comes to rest, as a part of the glass's radius.
  final double reach;

  /// Seconds since it went in.
  double age = 0;
}

class _KitLensState extends State<KitLens> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _Frame _frame = _Frame();
  final List<_Inside> _inside = <_Inside>[];
  Duration _last = Duration.zero;
  bool _still = false;

  /// Turns so far, and the speed now in turns a second.
  double _turn = 0;
  double _speed = 0;

  /// How far the water's top has moved.
  double _wave = 0;

  int _fedSeen = 0;
  int _waiting = 0;
  int _count = 0;
  double _sinceLast = 1;

  // The website's card and photo colours (gallery_drawing.dart).
  static const List<Color> _colours = <Color>[
    Color(0xFFF7C843),
    Color(0xFFD63A5E),
    Color(0xFF1F3F7A),
    Color(0xFF7EC8E8),
    Color(0xFFF3A6C0),
    Color(0xFFBFE5F5),
    Color(0xFF2D7DA8),
  ];

  @override
  void initState() {
    super.initState();
    _fedSeen = widget.fed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = KitStill.of(context);
    _wake();
  }

  @override
  void didUpdateWidget(KitLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    final more = widget.fed - _fedSeen;
    _fedSeen = widget.fed;
    if (more > 0) _waiting = math.min(KitLens.mostASecond, _waiting + more);
    _wake();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  bool get _busy =>
      widget.speed != 0 || _speed != 0 || _waiting > 0 || _inside.isNotEmpty;

  void _wake() {
    if (_still) {
      if (_ticker.isActive) _ticker.stop();
      _speed = 0;
      _waiting = 0;
      _inside.clear();
      _frame.ping();
      return;
    }
    if (!_ticker.isActive && _busy) {
      _last = Duration.zero;
      unawaited(_ticker.start());
    }
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : math.min(0.05, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    // The speed eases toward its aim, so a rest stops it within a second.
    final ease = widget.speed == 0 ? 5.5 : 3.2;
    _speed += (widget.speed - _speed) * math.min(1, dt * ease);
    if (widget.speed == 0 && _speed.abs() < 0.02) _speed = 0;
    _turn += _speed * dt;
    _wave += _speed.abs() * dt;
    _sinceLast += dt;
    if (_waiting > 0 && _sinceLast >= 1 / KitLens.mostASecond) {
      _waiting--;
      _sinceLast = 0;
      final n = _count++;
      _inside.add(
        _Inside(
          _colours[n % _colours.length],
          n * 2.39996, // the golden angle, so that they spread out
          0.25 + 0.35 * ((n * 7) % 5) / 4,
        ),
      );
      if (_inside.length > 8) _inside.removeAt(0);
    }
    final stay = KitLens.stay.inMicroseconds / 1e6;
    for (final one in _inside) {
      one.age += dt;
    }
    _inside.removeWhere((one) => one.age >= stay);
    _frame.ping();
    if (!_busy) _ticker.stop();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _LensPainter(this, _frame),
        ),
      ),
    ),
  );
}

/// Asks the painter for a new frame without building anything.
class _Frame extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _LensPainter extends CustomPainter {
  _LensPainter(this.lens, Listenable frame) : super(repaint: frame);

  final _KitLensState lens;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final centre = Offset(r, r);
    final all = Offset.zero & size;
    // The brass ring.
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: <Color>[
            Color(0xFFF7DC8A),
            Color(0xFFC99A35),
            Color(0xFF7A5717),
          ],
          stops: <double>[0, 0.6, 1],
        ).createShader(all),
    );
    final glass = r * 0.8;
    canvas
      ..drawCircle(
        centre,
        glass + r * 0.04,
        Paint()..color = const Color(0xFF1A1A1A),
      )
      ..save()
      ..clipPath(
        Path()..addOval(Rect.fromCircle(center: centre, radius: glass)),
      )
      ..drawRect(
        all,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.1, -0.2),
            radius: glass / r,
            colors: const <Color>[Color(0xFF2F7486), Color(0xFF0B2731)],
          ).createShader(all),
      );
    // What turns with the drum: the little cards and the bubbles.
    canvas
      ..save()
      ..translate(r, r)
      ..rotate(lens._turn * 2 * math.pi);
    final stay = KitLens.stay.inMicroseconds / 1e6;
    for (final one in lens._inside) {
      final left = 1 - one.age / stay;
      // It comes in at the edge of the glass and settles inside.
      final arrive = math.min(1, one.age / 0.3);
      final reach = glass * (0.9 - (0.9 - one.reach) * arrive);
      final side = glass * 0.32 * (0.6 + 0.4 * left);
      canvas
        ..save()
        ..rotate(one.angle)
        ..translate(reach, 0)
        ..rotate(lens._turn * 1.4 + one.angle)
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          Paint()
            ..color = one.colour.withValues(
              alpha: math.min(1, left * 1.5) * math.min(1, arrive * 2) * 0.9,
            ),
        )
        ..restore();
    }
    final bubble = Paint()..color = const Color(0x59FFFFFF);
    for (var b = 0; b < 6; b++) {
      final a = b * 1.05;
      canvas.drawCircle(
        Offset(math.cos(a), math.sin(a)) * glass * 0.55,
        glass * (0.05 + 0.03 * (b % 3)),
        bubble,
      );
    }
    canvas.restore();
    // The water stays low, as in a real drum, and its top moves while it turns.
    final level = r + glass * 0.18;
    final swell = glass * 0.06 * math.min(1, lens._speed.abs() * 1.5 + 0.25);
    double top(double x) =>
        level + math.sin(x / size.width * 9 + lens._wave * 18) * swell;
    final water = Path()..moveTo(0, size.height);
    for (var i = 0; i <= 24; i++) {
      final x = size.width * i / 24;
      water.lineTo(x, top(x));
    }
    water
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(water, Paint()..color = const Color(0xD91996B4));
    final foam = Paint()..color = const Color(0xFFFFFFFF);
    for (var f = 0; f < 9; f++) {
      final x = r - glass + (f + 0.5) * (glass * 2 / 9);
      canvas.drawCircle(
        Offset(x, top(x) - glass * 0.04),
        glass * (0.1 + 0.04 * ((f * 7) % 3)),
        foam,
      );
    }
    canvas.restore();
    // The glint stays where it is, like light on glass.
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: glass * 0.78),
      math.pi * 1.1,
      math.pi * 0.3,
      false,
      Paint()
        ..color = const Color(0xA6FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1, r * 0.06),
    );
  }

  @override
  bool shouldRepaint(_LensPainter oldDelegate) => oldDelegate.lens != lens;
}
