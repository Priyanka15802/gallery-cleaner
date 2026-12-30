import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:contracts/contracts.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../app_scope.dart';

/// The person's own pictures, passing by while the search opens them, until
/// the first shelf is there (B65, C42). Small and softly blurred, so that one
/// knows the colours of one's own picture but reads no writing and sees no
/// face; at most three at a time, each for about half a second. They show in
/// the empty places of the picture row and then drop into the lens.
///
/// Nothing is said about them: no word, no tap, nothing for a screen reader.
/// Where `KitStill` says so they do not move: the first three stay in their
/// places until the first shelf is there.
class PassingPictures extends StatefulWidget {
  const PassingPictures({required this.lens, super.key});

  /// The lens they drop into, when it is on the screen.
  final GlobalKey lens;

  /// At most this wide, so that nothing on them can be read.
  static const double side = 44;

  /// How many at a time.
  static const int most = 3;

  /// How long one stays, with its coming and going.
  static const Duration stay = Duration(milliseconds: 520);

  /// One that the phone does not show within this time makes room for the next.
  static const Duration patience = Duration(seconds: 5);

  @override
  State<PassingPictures> createState() => _PassingPicturesState();
}

class _Passing {
  _Passing(this.bytes, this.place, this.born);

  final Uint8List bytes;
  final int place;
  final Duration born;
}

class _PassingPicturesState extends State<PassingPictures>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _base = Duration.zero;
  Duration _now = Duration.zero;
  final List<_Passing> _shown = <_Passing>[];
  StreamSubscription<String>? _opening;
  Duration _lastTaken = Duration.zero;
  int _asking = 0;
  int _next = 0;
  bool _still = true;

  /// None passes twice: the search opens the newest ones too, a little later.
  final Set<String> _taken = <String>{};

  /// A new one at most this often, while they move.
  static const Duration _between = Duration(milliseconds: 180);

  /// The blur: the colours stay, writing and faces go.
  static final ui.ImageFilter _soft = ui.ImageFilter.blur(
    sigmaX: 3.5,
    sigmaY: 3.5,
    tileMode: TileMode.clamp,
  );

  @override
  void initState() {
    super.initState();
    final engine = AppScope.of(context).engine;
    if (engine is LookingApi) {
      _opening = (engine as LookingApi).lookingAt.listen(_take);
    }
  }

  @override
  void dispose() {
    unawaited(_opening?.cancel());
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _take(String id) async {
    if (_shown.length + _asking >= PassingPictures.most) return;
    if (!_still && _ticker.isActive && _now - _lastTaken < _between) return;
    if (!_taken.add(id)) return;
    _lastTaken = _now;
    _asking++;
    Uint8List? bytes;
    try {
      bytes = await AppScope.of(context).engine
          .thumbnail(id, size: 64)
          .timeout(PassingPictures.patience, onTimeout: () => null);
    } on Exception {
      bytes = null;
    } finally {
      _asking--;
    }
    if (!mounted || bytes == null) return;
    final place = _next++ % KitPictureRow.places;
    setState(() => _shown.add(_Passing(bytes!, place, _now)));
    if (!_still && !_ticker.isActive) unawaited(_ticker.start());
  }

  void _tick(Duration elapsed) {
    setState(() {
      _now = _base + elapsed;
      _shown.removeWhere((one) => _now - one.born >= PassingPictures.stay);
    });
    if (_shown.isEmpty) _rest();
  }

  void _rest() {
    _ticker.stop();
    _base = _now;
  }

  @override
  Widget build(BuildContext context) {
    _still = KitStill.of(context);
    if (_still && _ticker.isActive) _rest();
    // The phone has just said that it is well: the first ones came before that
    // and would stand there for good.
    if (!_still && !_ticker.isActive && _shown.isNotEmpty) {
      unawaited(_ticker.start());
    }
    return IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, space) {
            const gap = KitSpace.s;
            final cell =
                (space.maxWidth - (KitPictureRow.places - 1) * gap) /
                KitPictureRow.places;
            final toRight = Directionality.of(context) == TextDirection.ltr;
            final lens = _still ? null : _lensFromHere();
            return Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                for (final one in _shown)
                  _placed(
                    one,
                    Offset(
                      toRight
                          ? one.place * (cell + gap) + cell / 2
                          : space.maxWidth -
                                one.place * (cell + gap) -
                                cell / 2,
                      space.maxHeight / 2,
                    ),
                    lens,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The middle of the lens, seen from here.
  Offset? _lensFromHere() {
    final lens = widget.lens.currentContext?.findRenderObject();
    final here = context.findRenderObject();
    if (lens is! RenderBox || here is! RenderBox) return null;
    if (!lens.attached || !lens.hasSize || !here.attached) return null;
    return here.globalToLocal(
      lens.localToGlobal(lens.size.center(Offset.zero)),
    );
  }

  Widget _placed(_Passing one, Offset home, Offset? lens) {
    const side = PassingPictures.side;
    var at = home;
    var scale = 1.0;
    var seen = 1.0;
    if (!_still) {
      final t =
          ((_now - one.born).inMicroseconds /
                  PassingPictures.stay.inMicroseconds)
              .clamp(0.0, 1.0);
      if (t < 0.25) {
        final u = Curves.easeOut.transform(t / 0.25);
        scale = 0.6 + 0.4 * u;
        seen = u;
      } else if (t > 0.5) {
        final u = Curves.easeIn.transform((t - 0.5) / 0.5);
        if (lens != null) {
          // A little up first, then down into the lens.
          final via = Offset((home.dx + lens.dx) / 2, home.dy - 24);
          final v = 1 - u;
          at = home * (v * v) + via * (2 * v * u) + lens * (u * u);
        }
        scale = 1 - 0.75 * u;
        seen = u < 0.8 ? 1 : (1 - u) / 0.2;
      }
    }
    return Positioned(
      left: at.dx - side / 2,
      top: at.dy - side / 2,
      width: side,
      height: side,
      child: Opacity(
        opacity: seen.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: scale,
          child: ClipRRect(
            borderRadius: KitShape.picture,
            child: ImageFiltered(
              imageFilter: _soft,
              child: Image.memory(
                one.bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                // Never drawn sharper than it is shown.
                cacheWidth: 32,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
