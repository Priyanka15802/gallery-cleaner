import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lens.dart';
import 'measures.dart';
import 'still.dart';

/// Pictures that fly into the lens, or out of it and away (C42).
///
/// In: after the phone's yes, the moved images lift off their places and are
/// drawn into the lens. Out: when they are brought back, the lens turns the
/// other way, lets them out, and they fly up into the gallery.
///
/// It plays once, in under a second, and takes no taps. Screen readers skip
/// it. Put it behind the words of a screen, so that it never covers one.
/// Where `KitStill` says so it draws nothing and ends at once.
class KitLensFlight extends StatefulWidget {
  const KitLensFlight({
    super.key,
    required this.pictures,
    required this.lens,
    this.out = false,
    this.onEnd,
  });

  /// Each picture with where it stands on the screen. Only the first [most]
  /// fly; the others go with them unseen.
  final List<(Rect, Widget)> pictures;

  /// Where the lens stands on the screen.
  final Rect lens;

  /// Out of the lens and away, in place of into it.
  final bool out;

  /// Called once when it is over, also when nothing moved.
  final VoidCallback? onEnd;

  static const int most = 12;

  /// How long it plays, at most.
  static const Duration length = Duration(milliseconds: 950);

  @override
  State<KitLensFlight> createState() => _KitLensFlightState();
}

class _KitLensFlightState extends State<KitLensFlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: KitLensFlight.length,
  );

  /// Where this widget stands on the screen, once it is known.
  Offset? _origin;
  bool _ended = false;

  // In milliseconds.
  static const double _between = 22;
  static const double _lift = 110;
  static const double _fly = 430;
  static const double _outFirst = 80;
  static const double _outFly = 620;
  static const double _lensIn = 160;
  static const double _lensOut = 140;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  void _begin() {
    if (!mounted) return;
    if (KitStill.of(context) || widget.pictures.isEmpty) {
      _end();
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) {
      _end();
      return;
    }
    setState(() => _origin = box.localToGlobal(Offset.zero));
    unawaited(_time.forward().whenComplete(_end));
  }

  void _end() {
    if (_ended) return;
    _ended = true;
    widget.onEnd?.call();
  }

  @override
  void dispose() {
    _time.dispose();
    _end();
    super.dispose();
  }

  static double _part(double now, double from, double length) =>
      ((now - from) / length).clamp(0.0, 1.0);

  static Offset _bend(Offset a, Offset via, Offset b, double t) {
    final u = 1 - t;
    return a * (u * u) + via * (2 * u * t) + b * (t * t);
  }

  @override
  Widget build(BuildContext context) {
    final origin = _origin;
    if (origin == null) return const SizedBox.shrink();
    final lens = widget.lens.shift(-origin);
    final flying = widget.pictures.take(KitLensFlight.most).toList();
    final total = KitLensFlight.length.inMilliseconds.toDouble();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _time,
          builder: (context, _) {
            final now = _time.value * total;
            final children = <Widget>[];
            var arrived = 0;
            for (final (i, (rect, picture)) in flying.indexed) {
              final place = rect.shift(-origin);
              final (
                Offset centre,
                double scale,
                double turn,
                double seen,
              ) = widget.out
                  ? _outOf(lens.center, place, now, i)
                  : _into(lens.center, place, now, i);
              if (!widget.out && now >= i * _between + _lift + _fly) {
                arrived++;
              }
              if (seen <= 0) continue;
              children.add(
                Positioned(
                  left: centre.dx - place.width / 2,
                  top: centre.dy - place.height / 2,
                  width: place.width,
                  height: place.height,
                  child: Opacity(
                    opacity: seen,
                    child: Transform.rotate(
                      angle: turn,
                      child: Transform.scale(
                        scale: scale,
                        child: _Lifted(child: picture),
                      ),
                    ),
                  ),
                ),
              );
            }
            // The lens comes, turns while they pass, and goes.
            final grow = _part(now, 0, _lensIn);
            final shrink = _part(now, total - _lensOut, _lensOut);
            final side = lens.shortestSide;
            final lensWidget = Positioned(
              left: lens.center.dx - side / 2,
              top: lens.center.dy - side / 2,
              width: side,
              height: side,
              child: Opacity(
                opacity: (grow * (1 - shrink)).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale:
                      0.2 +
                      0.8 * Curves.easeOutCubic.transform(grow) -
                      0.6 * shrink,
                  child: KitLens(
                    size: side,
                    speed: widget.out ? -2.5 : 2.5,
                    fed: arrived,
                  ),
                ),
              ),
            );
            return Stack(
              clipBehavior: Clip.none,
              children: widget.out
                  ? <Widget>[lensWidget, ...children]
                  : <Widget>[...children, lensWidget],
            );
          },
        ),
      ),
    );
  }

  /// Lifts off its place, then is drawn into the lens.
  (Offset, double, double, double) _into(
    Offset lens,
    Rect place,
    double now,
    int i,
  ) {
    final start = i * _between;
    final lifted = _part(now, start, _lift);
    final from = place.center - Offset(0, 6 * lifted);
    if (now < start + _lift) {
      return (from, 1 + 0.07 * Curves.easeOut.transform(lifted), 0, 1);
    }
    final t = Curves.easeInCubic.transform(_part(now, start + _lift, _fly));
    final via = Offset(
      (from.dx + lens.dx) / 2 + (from.dx < lens.dx ? -40 : 40),
      math.min(from.dy, lens.dy) - 40,
    );
    final scale = 0.15 + 0.92 * math.pow(1 - t, 1.6);
    return (
      _bend(from, via, lens, t),
      scale.toDouble(),
      t * 2 * math.pi * 0.9,
      t >= 1 ? 0 : 1,
    );
  }

  /// Comes out of the lens, past its place, and up into the gallery.
  (Offset, double, double, double) _outOf(
    Offset lens,
    Rect place,
    double now,
    int i,
  ) {
    final start = _outFirst + i * _between;
    if (now < start) return (lens, 0.15, 0, 0);
    final f = Curves.easeOut.transform(_part(now, start, _outFly));
    final out = place.center - const Offset(0, 20);
    final up = Offset(
      place.center.dx + (place.center.dx - lens.dx) * 0.3,
      -place.height,
    );
    if (f <= 0.45) {
      final u = f / 0.45;
      final at = _bend(
        lens,
        Offset((lens.dx + out.dx) / 2, lens.dy + 30),
        out,
        u,
      );
      return (at, 0.15 + 0.92 * u, -(1 - f) * 2 * math.pi, 1);
    }
    final v = (f - 0.45) / 0.55;
    final at = _bend(out, out - const Offset(0, 40), up, v);
    return (at, 1.07 - 0.25 * v, -(1 - f) * 2 * math.pi, f >= 1 ? 0 : 1);
  }
}

/// A picture with a shadow, as when it is picked up.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: KitShape.picture,
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Color(0x47000000),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: ClipRRect(borderRadius: KitShape.picture, child: child),
  );
}
