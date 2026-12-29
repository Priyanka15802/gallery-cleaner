import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';
import 'picture_row.dart';
import 'room.dart';
import 'still.dart';
import 'type.dart';

/// One shelf in the list: its name, one line about it, and a few pictures.
class ShelfTile extends StatelessWidget {
  const ShelfTile({
    super.key,
    required this.title,
    required this.detail,
    this.detailRoom = const [],
    required this.onTap,
    this.pictures = const [],
    this.note,
    this.mark,
    this.news,
  });

  final String title;

  /// For example the count and size.
  final String detail;

  /// The longest that [detail] can become while it changes.
  final List<String> detailRoom;
  final VoidCallback? onTap;

  /// The first four are shown. With keys, a new one slides in.
  final List<Widget> pictures;

  /// One more quiet line, for example that these are never ticked.
  final String? note;

  /// A short word beside the title, such as the name of the paid version.
  final String? mark;

  /// How many are new since the last time, in a few words.
  final String? news;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final note = this.note;
    final mark = this.mark;
    final news = this.news == null
        ? null
        : Text(this.news!, style: KitType.label.copyWith(color: c.primary));
    final large = KitType.isLarge(context);
    final name = Text(
      title,
      style: KitType.heading.copyWith(color: c.text),
      // Already large. More would break "anniversaries" on a narrow phone.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.7),
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: _Weight(
          builder: (sway) => Material(
            color: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: KitShape.card,
              side: BorderSide(color: c.outlineSoft),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(KitSpace.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (mark == null)
                      name
                    else if (large)
                      // Beside the mark, large words would break in the middle.
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: KitSpace.xs,
                        children: [name, _Mark(mark)],
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: KitSpace.s,
                        children: [
                          Expanded(child: name),
                          _Mark(mark),
                        ],
                      ),
                    Row(
                      spacing: KitSpace.xs,
                      children: [
                        Expanded(
                          child: KitRoom(
                            detail,
                            room: detailRoom,
                            style: KitType.body.copyWith(color: c.textMuted),
                          ),
                        ),
                        if (!large) ?news,
                        // Says that the shelf opens.
                        if (onTap != null)
                          Icon(Icons.chevron_right_rounded, color: c.primary),
                      ],
                    ),
                    // Beside the line above, large words would break it.
                    if (large) ?news,
                    if (note != null)
                      Text(
                        note,
                        style: KitType.small.copyWith(color: c.textMuted),
                      ),
                    if (pictures.isNotEmpty) ...[
                      const SizedBox(height: KitSpace.m),
                      KitPictureRow(<Widget>[
                        for (final (i, p) in pictures.indexed)
                          _Swaying(key: p.key, sway: sway, place: i, child: p),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short word on its own colour.
class _Mark extends StatelessWidget {
  const _Mark(this.word);

  final String word;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KitSpace.s,
        vertical: KitSpace.hair,
      ),
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: KitShape.picture,
      ),
      child: Text(word, style: KitType.small.copyWith(color: c.onAccent)),
    );
  }
}

/// A shelf with a little weight (C42): pressed, it sinks a little, and let go
/// it springs back and its pictures sway and settle. Only a finger starts it,
/// it never holds up the tap, and it does nothing where `KitStill` says so.
class _Weight extends StatefulWidget {
  const _Weight({required this.builder});

  final Widget Function(Animation<double> sway) builder;

  @override
  State<_Weight> createState() => _WeightState();
}

class _WeightState extends State<_Weight> with TickerProviderStateMixin {
  /// 1 pressed in, 0 at rest. A spring takes it a little past 0.
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
  );

  /// From 0 to 1 once after the finger lets go.
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 520,
    ratio: 0.45,
  );

  @override
  void dispose() {
    _press.dispose();
    _sway.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent _) {
    if (KitStill.of(context)) return;
    _press
        .animateTo(1, duration: KitMotion.quick, curve: KitMotion.curve)
        .ignore();
  }

  void _up(PointerEvent _) {
    if (_press.value == 0 && !_press.isAnimating) return;
    if (KitStill.of(context)) {
      _press.value = 0;
      return;
    }
    _press.animateWith(SpringSimulation(_spring, _press.value, 0, 0)).ignore();
    _sway.forward(from: 0).ignore();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: AnimatedBuilder(
      animation: _press,
      builder: (context, child) =>
          Transform.scale(scale: 1 - 0.015 * _press.value, child: child),
      child: widget.builder(_sway),
    ),
  );
}

/// One picture of a shelf, tipping a little while the shelf settles.
class _Swaying extends StatelessWidget {
  const _Swaying({
    super.key,
    required this.sway,
    required this.place,
    required this.child,
  });

  final Animation<double> sway;
  final int place;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: sway,
    builder: (context, child) {
      final t = sway.value;
      // Nothing at rest, so that a still shelf draws exactly as before.
      if (t == 0 || t == 1) return child!;
      final side = place.isOdd ? 1 : -1;
      final angle =
          math.sin(t * 3 * math.pi) *
          (1 - t) *
          0.045 *
          side *
          (1 - place * 0.15);
      return Transform.rotate(angle: angle, child: child);
    },
    child: child,
  );
}
