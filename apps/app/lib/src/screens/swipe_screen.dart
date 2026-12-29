import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../state/review_controller.dart';
import '../state/swipe_session.dart';
import '../widgets/page_body.dart';
import '../widgets/thumbnail.dart';
import '../words.dart';

/// One image at a time: left for the bin, right to keep. The two buttons do
/// the same for everyone who cannot or does not want to swipe.
///
/// Closes with true when the person wants to move what is ticked.
class SwipeScreen extends StatefulWidget {
  const SwipeScreen(this.session, {required this.review, super.key});

  final SwipeSession session;
  final ReviewController review;

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen>
    with SingleTickerProviderStateMixin {
  /// How far an image has to go before letting go decides, as a part of the
  /// width.
  static const double _far = 0.3;

  /// Faster than this, in points a second, a short swipe is enough.
  static const double _fast = 700;

  // Unbounded, so that a spring can take it a little past its end.
  late final AnimationController _motion = AnimationController.unbounded(
    vsync: this,
  )..addListener(() => setState(() {}));

  /// Where the phone is not tired, the image has a little weight (C42): it
  /// tips around the finger, springs back when let go too early, and a decided
  /// one goes down into its button, which takes it with a small give.
  bool get _weight => !KitStill.of(context);

  /// The image glides back on a spring, not on a curve.
  bool _springy = false;

  /// The finger holds the image in its lower half, so it tips the other way.
  bool _heldLow = false;

  /// Where a decided image goes: the middle of its button, from the middle of
  /// the image. Null to leave sideways, as without weight.
  Offset? _target;

  /// How often each button has taken an image, so that it gives once more.
  int _intoBin = 0;
  int _intoKeep = 0;

  final GlobalKey _stack = GlobalKey();
  final GlobalKey _binButton = GlobalKey();
  final GlobalKey _keepButton = GlobalKey();

  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 380,
    ratio: 0.55,
  );

  /// How long a decided image takes into its button.
  static const Duration _into = Duration(milliseconds: 340);

  /// Where the finger has the current image.
  double _drag = 0;

  /// The image that has been decided and is on its way out, and its side.
  Finding? _leaving;
  double _side = 0;

  /// Where the running movement began.
  double _from = 0;

  double _width = 0;

  SwipeSession get _session => widget.session;

  /// 1 at the start of a movement, 0 at its end.
  double get _rest => _springy
      ? 1 - _motion.value
      : 1 - KitMotion.curve.transform(_motion.value.clamp(0.0, 1.0));

  /// The current image, held by a finger or gliding to its place.
  double get _offset =>
      _motion.isAnimating && _leaving == null ? _from * _rest : _drag;

  double get _leavingOffset =>
      _from * _rest + _side * _width * 1.3 * (1 - _rest);

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Future<void> _run({double speed = 0}) async {
    final weight = _weight;
    _springy = weight && _leaving == null && _from != 0;
    _motion.value = 0;
    try {
      if (_springy) {
        // The finger's speed, as parts of the way a second.
        final start = (-speed / _from).clamp(-30.0, 30.0);
        await _motion
            .animateWith(SpringSimulation(_spring, 0, 1, start))
            .orCancel;
      } else {
        await _motion
            .animateTo(
              1,
              duration: KitMotion.of(
                context,
                weight && _target != null ? _into : KitMotion.move,
              ),
            )
            .orCancel;
      }
    } on TickerCanceled {
      // Another movement has taken over.
      return;
    }
    if (!mounted) return;
    setState(() {
      // It lands in its button, which gives a little.
      if (_leaving != null && _target != null) {
        _side < 0 ? _intoBin++ : _intoKeep++;
      }
      _leaving = null;
      _springy = false;
    });
  }

  /// The middle of a button, from the middle of the image.
  Offset? _toButton({required bool forBin}) {
    final button = (forBin ? _binButton : _keepButton).currentContext
        ?.findRenderObject();
    final stack = _stack.currentContext?.findRenderObject();
    if (button is! RenderBox || stack is! RenderBox) return null;
    if (!button.attached || !stack.attached) return null;
    return button.localToGlobal(button.size.center(Offset.zero)) -
        stack.localToGlobal(stack.size.center(Offset.zero));
  }

  void _choose({required bool forBin}) {
    final finding = _session.current;
    if (finding == null) return;
    KitTouch.tick();
    _from = _offset;
    _side = forBin ? -1 : 1;
    _target = _weight ? _toButton(forBin: forBin) : null;
    setState(() {
      _session.choose(forBin: forBin);
      _leaving = finding;
      _drag = 0;
    });
    _run();
  }

  void _undo() {
    if (!_session.canUndo) return;
    KitTouch.tick();
    setState(() {
      _leaving = null;
      _drag = 0;
      // It comes back from where it went.
      _from = (_session.undo() ? -1 : 1) * _width;
    });
    _run();
  }

  void _pick(DragStartDetails details) {
    final stack = _stack.currentContext?.findRenderObject();
    _heldLow =
        stack is RenderBox && details.localPosition.dy > stack.size.height / 2;
    _drag = _offset;
    // An image on its way out is not in the way.
    if (_leaving == null) _motion.stop();
  }

  void _pull(DragUpdateDetails details) =>
      setState(() => _drag += details.delta.dx);

  void _letGo(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    // A quick flick back means "no, wait".
    final decided = speed.abs() > _fast
        ? speed.sign == _drag.sign
        : _drag.abs() > _width * _far;
    decided ? _choose(forBin: _drag < 0) : _glideBack(speed: speed);
  }

  void _glideBack({double speed = 0}) {
    // A plain touch also ends here.
    if (_drag == 0) return;
    setState(() {
      _from = _drag;
      _drag = 0;
      _leaving = null;
    });
    _run(speed: speed);
  }

  /// The decided image on its way down into its button, or null to leave
  /// sideways.
  _Flight? get _flight {
    final target = _target;
    if (target == null || !_weight) return null;
    final t = KitMotion.curve.transform(_motion.value.clamp(0.0, 1.0));
    final start = Offset(_from, 0);
    final lift = math.sin(t * math.pi) * KitSpace.xl;
    return _Flight(
      at: Offset.lerp(start, target, t)! - Offset(0, lift),
      scale: 1 - 0.9 * t,
      angle:
          (_width > 0 ? _from / _width * 0.12 : 0) * (1 - t) + _side * 0.25 * t,
      opacity: t < 0.8 ? 1 : (1 - t) / 0.2,
    );
  }

  void _why(Finding finding) {
    final text = AppText.of(context);
    showKitSheet<void>(
      context,
      title: text.whyHere,
      message: text.why(finding).join('\n'),
    ).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final finding = _session.current;
    return Scaffold(
      appBar: AppBar(
        title: finding == null
            ? null
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text.scanProgress(
                    text.number(_session.place + 1),
                    text.number(_session.items.length),
                  ),
                ),
              ),
        actions: <Widget>[
          if (finding != null)
            IconButton(
              onPressed: () => _why(finding),
              tooltip: text.whyHere,
              icon: const Icon(Icons.help_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: finding == null
            ? _Over(_session, review: widget.review, onUndo: _undo)
            : Padding(
                padding: const EdgeInsets.fromLTRB(
                  KitSpace.screen,
                  0,
                  KitSpace.screen,
                  KitSpace.s,
                ),
                // Or an iPhone's largest letters leave the image no height, and
                // a person decides about something they cannot see.
                child: KitBarText(child: _page(finding)),
              ),
      ),
    );
  }

  /// The image above the buttons, or beside them on a phone on its side,
  /// where large text would leave the image no height.
  Widget _page(Finding finding) => LayoutBuilder(
    builder: (context, space) {
      final sideways = space.maxWidth > space.maxHeight;
      final choices = _Choices(
        binKey: _binButton,
        keepKey: _keepButton,
        intoBin: _intoBin,
        intoKeep: _intoKeep,
        stacked: sideways || KitType.isLarge(context),
        onBin: () => _choose(forBin: true),
        onKeep: () => _choose(forBin: false),
        onUndo: _session.canUndo ? _undo : null,
      );
      final image = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: KitSpace.s,
        children: <Widget>[
          Expanded(child: _images(finding)),
          _About(finding, session: _session),
        ],
      );
      if (!sideways) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: KitSpace.s,
          children: <Widget>[
            Expanded(child: image),
            KitPageWidth(child: choices),
          ],
        );
      }
      return Row(
        spacing: KitSpace.m,
        children: <Widget>[
          Expanded(flex: 3, child: image),
          Expanded(
            flex: 2,
            child: Center(child: SingleChildScrollView(child: choices)),
          ),
        ],
      );
    },
  );

  Widget _images(Finding finding) => LayoutBuilder(
    builder: (context, space) {
      _width = space.maxWidth;
      final text = AppText.of(context);
      final next = _session.next;
      final leaving = _leaving;
      return GestureDetector(
        key: _stack,
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onHorizontalDragStart: _pick,
        onHorizontalDragUpdate: _pull,
        onHorizontalDragEnd: _letGo,
        onHorizontalDragCancel: _glideBack,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          // The keys let an image keep its picture when it comes to the front.
          children: <Widget>[
            if (next != null)
              ExcludeSemantics(
                key: ValueKey<String>(next.item.id),
                child: _Card(next),
              ),
            Semantics(
              key: ValueKey<String>(finding.item.id),
              container: true,
              image: true,
              label: text.spoken(finding.item),
              child: _Card(
                finding,
                offset: _offset,
                width: _width,
                tip: _weight && _heldLow ? -1 : 1,
                // Not while it springs back past its place.
                words: !_springy,
              ),
            ),
            if (leaving != null)
              ExcludeSemantics(
                key: ValueKey<String>(leaving.item.id),
                child: _Card(
                  leaving,
                  offset: _leavingOffset,
                  width: _width,
                  flight: _flight,
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// One image, and while it moves, the word for the side it is moving to.
class _Card extends StatelessWidget {
  const _Card(
    this.finding, {
    this.offset = 0,
    this.width = 1,
    this.tip = 1,
    this.words = true,
    this.flight,
  });

  final Finding finding;
  final double offset;
  final double width;

  /// -1 tips it the other way, as when it is held low.
  final double tip;

  /// Shows the word for the side it moves to.
  final bool words;

  /// On its way into a button. Takes the place of [offset].
  final _Flight? flight;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final part = width > 0 ? (offset / width).clamp(-1.0, 1.0) : 0.0;
    final forBin = offset < 0;
    final flight = this.flight;
    final card = Container(
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: KitShape.card,
      ),
      // Sets it off from the image behind it.
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: colors.outlineSoft),
        borderRadius: KitShape.card,
      ),
      child: ClipRRect(
        borderRadius: KitShape.card,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Thumbnail(finding.item.id, size: 1024, fit: BoxFit.contain),
            if (finding.item.isVideo)
              Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 56,
                    color: colors.text,
                  ),
                ),
              ),
            if (offset != 0 && words && flight == null)
              Align(
                // On the side that stays in sight.
                alignment: forBin ? Alignment.topRight : Alignment.topLeft,
                child: Opacity(
                  opacity: (part.abs() * 4).clamp(0.0, 1.0),
                  child: Container(
                    margin: const EdgeInsets.all(KitSpace.m),
                    padding: const EdgeInsets.symmetric(
                      horizontal: KitSpace.m,
                      vertical: KitSpace.s,
                    ),
                    decoration: BoxDecoration(
                      color: forBin ? colors.primary : colors.primarySoft,
                      borderRadius: KitShape.button,
                    ),
                    child: Text(
                      forBin ? text.swipeBin : text.swipeKeep,
                      style: KitType.label.copyWith(
                        color: forBin ? colors.onPrimary : colors.onPrimarySoft,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (flight != null) {
      return Opacity(
        opacity: flight.opacity.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: flight.at,
          child: Transform.rotate(
            angle: flight.angle,
            child: Transform.scale(scale: flight.scale, child: card),
          ),
        ),
      );
    }
    return Transform.translate(
      offset: Offset(offset, 0),
      child: Transform.rotate(angle: part * 0.12 * tip, child: card),
    );
  }
}

/// Where a decided image is on its way into its button.
class _Flight {
  const _Flight({
    required this.at,
    required this.scale,
    required this.angle,
    required this.opacity,
  });

  final Offset at;
  final double scale;
  final double angle;
  final double opacity;
}

/// A button that gives a little each time an image lands in it (C42). The
/// count says when: it plays once each time the count grows.
class _Gives extends StatelessWidget {
  const _Gives({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count == 0 || KitStill.of(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(count),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (context, t, child) => Transform.scale(
        scale:
            1 -
            0.06 * math.sin(t * math.pi) * (1 - t * 0.6) +
            0.02 * math.sin(t * 2 * math.pi) * t,
        child: child,
      ),
      child: child,
    );
  }
}

/// Day and size. Read aloud each time the next image comes.
class _About extends StatelessWidget {
  const _About(this.finding, {required this.session});

  final Finding finding;
  final SwipeSession session;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final about =
        '${text.spoken(finding.item)}, ${text.size(finding.item.bytes)}';
    final place = text.scanProgress(
      text.number(session.place + 1),
      text.number(session.items.length),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      label: '$place. $about',
      excludeSemantics: true,
      child: Text(
        about,
        textAlign: TextAlign.center,
        style: KitType.small.copyWith(color: KitColors.of(context).textMuted),
      ),
    );
  }
}

/// The same choices without swiping, each on its own side.
class _Choices extends StatelessWidget {
  const _Choices({
    required this.binKey,
    required this.keepKey,
    required this.intoBin,
    required this.intoKeep,
    required this.stacked,
    required this.onBin,
    required this.onKeep,
    required this.onUndo,
  });

  /// One below the other, where they are too long to stand side by side.
  final bool stacked;
  final VoidCallback onBin;
  final VoidCallback onKeep;
  final VoidCallback? onUndo;

  /// Where a decided image goes, and how often each has taken one.
  final GlobalKey binKey;
  final GlobalKey keepKey;
  final int intoBin;
  final int intoKeep;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final bin = _Gives(
      key: binKey,
      count: intoBin,
      child: KitButton(
        label: text.swipeBin,
        icon: Icons.delete_outline_rounded,
        kind: KitButtonKind.secondary,
        onPressed: onBin,
      ),
    );
    final keep = _Gives(
      key: keepKey,
      count: intoKeep,
      child: KitButton(
        label: text.swipeKeep,
        icon: Icons.photo_outlined,
        kind: KitButtonKind.secondary,
        onPressed: onKeep,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (stacked) ...<Widget>[
          bin,
          const SizedBox(height: KitSpace.s),
          keep,
        ] else
          Row(
            spacing: KitSpace.s,
            children: <Widget>[
              Expanded(child: bin),
              Expanded(child: keep),
            ],
          ),
        KitButton(
          label: text.swipeUndo,
          kind: KitButtonKind.quiet,
          onPressed: onUndo,
        ),
      ],
    );
  }
}

/// After the last image: what was chosen, and what can happen next.
class _Over extends StatelessWidget {
  const _Over(this.session, {required this.review, required this.onUndo});

  final SwipeSession session;
  final ReviewController review;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final ticked = review.tickedCount;
    final kept = session.keptIds.length;
    final muted = KitType.body.copyWith(color: KitColors.of(context).textMuted);
    final picked = text.reviewPicked(ticked, text.number(ticked));
    return PageBody(
      actions: <Widget>[
        if (ticked > 0)
          KitButton(
            label: text.reviewMove,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        KitButton(
          label: text.swipeSeeAll,
          kind: KitButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        KitButton(
          label: text.swipeUndo,
          kind: KitButtonKind.quiet,
          onPressed: onUndo,
        ),
      ],
      children: <Widget>[
        Semantics(
          header: true,
          namesRoute: KitHeading.namesScreens ? true : null,
          liveRegion: true,
          child: Text(text.swipeOver, style: KitType.title),
        ),
        Text(
          ticked > 0 ? '$picked, ${text.size(review.tickedBytes)}' : picked,
          style: KitType.label,
        ),
        if (kept > 0)
          Text(text.swipeKept(kept, text.number(kept)), style: KitType.body),
        if (ticked > 0) Text(text.scanNothingMoves, style: muted),
      ],
    );
  }
}
