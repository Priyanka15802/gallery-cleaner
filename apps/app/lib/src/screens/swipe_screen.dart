import 'package:contracts/contracts.dart';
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

  late final AnimationController _motion = AnimationController(vsync: this)
    ..addListener(() => setState(() {}));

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
  double get _rest => 1 - KitMotion.curve.transform(_motion.value);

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

  Future<void> _run() async {
    _motion.duration = KitMotion.of(context, KitMotion.move);
    try {
      await _motion.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Another movement has taken over.
      return;
    }
    if (mounted) setState(() => _leaving = null);
  }

  void _choose({required bool forBin}) {
    final finding = _session.current;
    if (finding == null) return;
    KitTouch.tick();
    _from = _offset;
    _side = forBin ? -1 : 1;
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

  void _pick(DragStartDetails _) {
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
    decided ? _choose(forBin: _drag < 0) : _glideBack();
  }

  void _glideBack() {
    // A plain touch also ends here.
    if (_drag == 0) return;
    setState(() {
      _from = _drag;
      _drag = 0;
      _leaving = null;
    });
    _run();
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
                child: _page(finding),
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
              child: _Card(finding, offset: _offset, width: _width),
            ),
            if (leaving != null)
              ExcludeSemantics(
                key: ValueKey<String>(leaving.item.id),
                child: _Card(leaving, offset: _leavingOffset, width: _width),
              ),
          ],
        ),
      );
    },
  );
}

/// One image, and while it moves, the word for the side it is moving to.
class _Card extends StatelessWidget {
  const _Card(this.finding, {this.offset = 0, this.width = 1});

  final Finding finding;
  final double offset;
  final double width;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final part = width > 0 ? (offset / width).clamp(-1.0, 1.0) : 0.0;
    final forBin = offset < 0;
    return Transform.translate(
      offset: Offset(offset, 0),
      child: Transform.rotate(
        angle: part * 0.12,
        child: Container(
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
                if (offset != 0)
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
                            color: forBin
                                ? colors.onPrimary
                                : colors.onPrimarySoft,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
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

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final bin = KitButton(
      label: text.swipeBin,
      icon: Icons.delete_outline_rounded,
      kind: KitButtonKind.secondary,
      onPressed: onBin,
    );
    final keep = KitButton(
      label: text.swipeKeep,
      icon: Icons.photo_outlined,
      kind: KitButtonKind.secondary,
      onPressed: onKeep,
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
