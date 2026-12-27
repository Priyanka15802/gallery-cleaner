import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'measures.dart';

/// Four small square pictures beside each other. Empty places stay empty.
///
/// Give each picture a key. Then a new one slides in from the start, the others
/// make room, and the last one leaves. With less movement asked for, they
/// simply change.
class KitPictureRow extends StatefulWidget {
  const KitPictureRow(this.pictures, {super.key, this.showPlaces = false});

  /// How many fit.
  static const int places = 4;

  /// The first four are shown.
  final List<Widget> pictures;

  /// Shows where pictures will be, as long as there are none.
  final bool showPlaces;

  @override
  State<KitPictureRow> createState() => _KitPictureRowState();
}

class _KitPictureRowState extends State<KitPictureRow> {
  static const double _gap = KitSpace.s;

  /// On their way out at the end.
  List<Widget> _leaving = const <Widget>[];

  /// The pictures there from the start do not slide in.
  bool _started = false;

  static List<Widget> _shown(KitPictureRow row) =>
      row.pictures.take(KitPictureRow.places).toList();

  @override
  void didUpdateWidget(KitPictureRow old) {
    super.didUpdateWidget(old);
    _started = true;
    final now = <Key?>{for (final p in _shown(widget)) p.key};
    final before = <Key?>{for (final p in _shown(old)) p.key};
    if (now.length == before.length && now.containsAll(before)) return;
    _leaving = MediaQuery.disableAnimationsOf(context)
        ? const <Widget>[]
        : <Widget>[
            for (final p in _shown(old))
              if (p.key != null && !now.contains(p.key)) p,
          ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    final empty = colors.surfaceMuted;
    final toRight = Directionality.of(context) == TextDirection.ltr;
    final shown = _shown(widget);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, space) {
          final side =
              (space.maxWidth - (KitPictureRow.places - 1) * _gap) /
              KitPictureRow.places;

          Widget at(int place, Widget picture, {bool leaves = false}) =>
              TweenAnimationBuilder<double>(
                key: picture.key ?? ValueKey<int>(place),
                tween: Tween<double>(
                  begin: _started && picture.key != null ? -1 : place * 1.0,
                  end: place * 1.0,
                ),
                duration: KitMotion.of(context, KitMotion.arrive),
                curve: KitMotion.curve,
                onEnd: leaves && _leaving.isNotEmpty
                    ? () => setState(() => _leaving = const <Widget>[])
                    : null,
                builder: (context, x, child) => Transform.translate(
                  offset: Offset((toRight ? x : -x) * (side + _gap), 0),
                  child: child,
                ),
                child: SizedBox.square(
                  dimension: side,
                  child: ClipRRect(
                    borderRadius: KitShape.picture,
                    child: DecoratedBox(
                      decoration: KitShape.pictureEdge(colors),
                      position: DecorationPosition.foreground,
                      child: ColoredBox(color: empty, child: picture),
                    ),
                  ),
                ),
              );

          return SizedBox(
            height: side,
            // A stack does not clip what only slides out of it.
            child: ClipRect(
              child: Stack(
                alignment: AlignmentDirectional.topStart,
                fit: StackFit.expand,
                children: <Widget>[
                  if (widget.showPlaces)
                    Row(
                      spacing: _gap,
                      children: <Widget>[
                        for (var i = 0; i < KitPictureRow.places; i++)
                          Expanded(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: empty,
                                borderRadius: KitShape.picture,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                      ],
                    ),
                  for (final p in _leaving)
                    _start(at(KitPictureRow.places, p, leaves: true)),
                  for (final (i, p) in shown.indexed) _start(at(i, p)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Keeps the square, although the stack fills its space. The key has to be
  /// on the outside, or a picture would start anew when it changes place.
  static Widget _start(Widget picture) => Align(
    key: picture.key,
    alignment: AlignmentDirectional.topStart,
    child: picture,
  );
}
