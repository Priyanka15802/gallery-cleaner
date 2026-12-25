import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/review_controller.dart';
import '../state/swipe_session.dart';
import '../widgets/large_view.dart';
import '../widgets/thumbnail.dart';
import '../words.dart';
import 'swipe_screen.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({required this.shelf, super.key});

  final Shelf shelf;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final ReviewController _review = ReviewController(
    AppScope.of(context).engine,
    widget.shelf,
    binLog: AppScope.of(context).binLog,
  );

  /// From the first press until everything is decided.
  bool _asking = false;

  /// The phone is at work.
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_review.load());
  }

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _move() async {
    if (_asking) return;
    _asking = true;
    try {
      await _moveTicked();
    } finally {
      _asking = false;
      if (mounted) setState(() => _moving = false);
    }
  }

  Future<void> _moveTicked() async {
    final scope = AppScope.of(context);
    final text = AppText.of(context);
    final navigator = Navigator.of(context);
    if (proShelves.contains(widget.shelf) &&
        await scope.store.status().first != ProStatus.pro) {
      if (mounted) unawaited(navigator.pushNamed(Routes.pro));
      return;
    }
    if (!mounted) return;
    final ids = _review.tickedIds;
    final yes = await showKitSheet<bool>(
      context,
      title: text.confirmTitle(ids.length, text.number(ids.length)),
      message: text.confirmBody(ids.length),
      child: Text(
        text.confirmSize(text.size(_review.tickedBytes)),
        style: KitType.label,
      ),
      actions: (context) => <Widget>[
        KitButton(
          label: text.reviewMove,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        KitButton(
          label: text.cancel,
          kind: KitButtonKind.quiet,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    if (yes != true || !mounted) return;
    setState(() => _moving = true);
    await scope.binLog.asking(ids);
    final BinResult result;
    try {
      result = await scope.engine.moveToBin(ids);
    } on Exception {
      KitTouch.failed();
      _say(text.someFailed(ids.length, text.number(ids.length)));
      return;
    }
    // First of all, so that they can be brought back whatever happens next.
    // Without a no from the person, a failed one may still move: the phone's
    // question can stay open after we stopped hearing from it.
    final open = result.failedIds.toSet();
    await scope.binLog.answered(
      moved: result.changedIds,
      notMoved: result.cancelledByPerson
          ? ids.where((id) => !open.contains(id))
          : const <String>[],
    );
    if (!mounted) return;
    if (result.changedIds.isEmpty) {
      final failed = result.failedIds.length;
      if (result.cancelledByPerson || failed == 0) {
        _say(text.moveCancelled);
      } else {
        KitTouch.failed();
        _say(text.someFailed(failed, text.number(failed)));
      }
      return;
    }
    KitTouch.done();
    unawaited(navigator.pushReplacementNamed(Routes.done, arguments: result));
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _enlarge(Finding finding) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => LargeView(finding, review: _review),
      ),
    ),
  );

  /// One image at a time. Choices for the bin come back as ticks.
  Future<void> _swipe() async {
    final session = SwipeSession(_review);
    final move = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        // Also keeps the iPhone's swipe from the edge from closing the screen
        // when the person means the image.
        fullscreenDialog: true,
        builder: (_) => SwipeScreen(session, review: _review),
      ),
    );
    await _review.keep(session.keptIds);
    if (move == true && mounted) await _move();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Scaffold(
      appBar: AppBar(
        // The bar has room for one line. Large text goes below it instead.
        title: KitType.isLarge(context)
            ? null
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text.shelf(widget.shelf)),
              ),
      ),
      body: SafeArea(
        top: false,
        bottom: !_review.canPick,
        child: ListenableBuilder(
          listenable: _review,
          builder: (context, _) => CustomScrollView(
            slivers: <Widget>[
              SliverToBoxAdapter(child: _Top(_review)),
              if (widget.shelf == Shelf.notSure && !_review.isLoading)
                SliverToBoxAdapter(child: _OneByOne(_review, onStart: _swipe)),
              for (final group in _review.groups) ...<Widget>[
                if (_review.canPick)
                  SliverToBoxAdapter(child: _GroupHead(group, review: _review)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: KitSpace.xs),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 140,
                          mainAxisSpacing: KitSpace.xs,
                          crossAxisSpacing: KitSpace.xs,
                        ),
                    itemCount: group.items.length,
                    itemBuilder: (context, i) => _ReviewTile(
                      group.items[i],
                      key: ValueKey<String>(group.items[i].item.id),
                      review: _review,
                      onEnlarge: _enlarge,
                    ),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: KitSpace.l)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _review.canPick
          ? _MoveBar(_review, moving: _moving, onMove: _move)
          : null,
    );
  }
}

/// What this shelf is about and how to use it, or why it is empty.
class _Top extends StatelessWidget {
  const _Top(this.review);

  final ReviewController review;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final note = text.shelfNote(review.shelf);
    final muted = KitType.body.copyWith(color: KitColors.of(context).textMuted);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        KitSpace.screen,
        0,
        KitSpace.screen,
        KitSpace.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: KitSpace.s,
        children: <Widget>[
          if (KitType.isLarge(context))
            Semantics(
              header: true,
              child: Text(text.shelf(review.shelf), style: KitType.heading),
            ),
          if (note != null) Text(note, style: KitType.label),
          if (proShelves.contains(review.shelf) && !review.isEmpty)
            const _ProNote(),
          if (review.hasFailed && review.isEmpty)
            CalmNote(
              icon: Icons.refresh_rounded,
              title: text.scanFailed,
              message: text.calmNothingChanged,
              action: KitButton(label: text.tryAgain, onPressed: review.load),
            )
          else if (review.hasFailed) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: Text(text.scanFailed, style: KitType.body),
            ),
            KitButton(label: text.tryAgain, onPressed: review.load),
          ] else if (!review.isEmpty)
            Text(
              review.canPick ? text.reviewHint : text.reviewHintProtected,
              style: muted,
            )
          else if (!review.isLoading)
            CalmNote(
              icon: Icons.photo_library_outlined,
              title: text.reviewEmpty,
              action: KitButton(
                label: text.backToShelves,
                kind: KitButtonKind.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Said before anyone goes through a whole shelf, not after "Move to bin".
class _ProNote extends StatefulWidget {
  const _ProNote();

  @override
  State<_ProNote> createState() => _ProNoteState();
}

class _ProNoteState extends State<_ProNote> {
  late final Stream<ProStatus> _status = AppScope.of(context).store.status();

  @override
  Widget build(BuildContext context) => StreamBuilder<ProStatus>(
    stream: _status,
    builder: (context, status) => status.hasData && status.data != ProStatus.pro
        ? Text(AppText.of(context).reviewProNote, style: KitType.body)
        : const SizedBox.shrink(),
  );
}

/// The way into [SwipeScreen], while something is undecided.
class _OneByOne extends StatelessWidget {
  const _OneByOne(this.review, {required this.onStart});

  final ReviewController review;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return ListenableBuilder(
      listenable: review.ticks,
      builder: (context, _) => review.undecided.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                KitSpace.screen,
                0,
                KitSpace.screen,
                KitSpace.m,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: KitSpace.s,
                children: <Widget>[
                  KitButton(
                    label: text.swipeStart,
                    kind: KitButtonKind.secondary,
                    onPressed: onStart,
                  ),
                  Text(
                    text.swipeHow,
                    textAlign: TextAlign.center,
                    style: KitType.small.copyWith(
                      color: KitColors.of(context).textMuted,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// The festival's name, where there is one, and one button for all its ticks.
class _GroupHead extends StatelessWidget {
  const _GroupHead(this.group, {required this.review});

  final ReviewGroup group;
  final ReviewController review;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final count = group.items.length;
    final bytes = group.items.fold(0, (sum, f) => sum + f.item.bytes);
    final named = review.shelf == Shelf.festivals;
    return ListenableBuilder(
      listenable: review.ticks,
      builder: (context, _) {
        final hasTicks = review.hasTicks(group);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            KitSpace.screen,
            KitSpace.s,
            KitSpace.m,
            KitSpace.s,
          ),
          child: OverflowBar(
            alignment: named
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.start,
            children: <Widget>[
              if (named)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        text.festival(group.festivalKey),
                        style: KitType.heading,
                      ),
                    ),
                    Text(
                      text.scanFound(
                        count,
                        text.number(count),
                        text.size(bytes),
                      ),
                      style: KitType.small.copyWith(
                        color: KitColors.of(context).textMuted,
                      ),
                    ),
                  ],
                ),
              if (hasTicks || review.hasPicks(group))
                KitButton(
                  label: hasTicks ? text.reviewUntickAll : text.reviewTickPicks,
                  kind: KitButtonKind.quiet,
                  wide: false,
                  onPressed: () => hasTicks
                      ? review.untickAll(group)
                      : review.tickPicks(group),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile(
    this.finding, {
    required this.review,
    required this.onEnlarge,
    super.key,
  });

  final Finding finding;
  final ReviewController review;
  final ValueChanged<Finding> onEnlarge;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final id = finding.item.id;
    final stays = finding.guards.isNotEmpty || finding.isBestCopy;
    final label = <String>[
      text.spoken(finding.item),
      if (finding.isBestCopy) text.whyBestCopy,
      for (final guard in finding.guards) text.guard(guard),
    ].join('. ');
    final picture = Thumbnail(id);
    return ListenableBuilder(
      listenable: review.ticks,
      builder: (context, _) => ImageTile(
        image: picture,
        ticked: review.isTicked(id),
        semanticLabel: label,
        badge: stays
            ? Icons.shield_outlined
            : finding.item.isVideo
            ? Icons.play_arrow_rounded
            : null,
        onTap: review.canPick ? () => review.toggle(id) : null,
        // Where nothing can be ticked, a tap does the same.
        onHold: () => onEnlarge(finding),
        holdLabel: text.reviewEnlarge,
      ),
    );
  }
}

/// How many are ticked, how large they are, and the one button.
class _MoveBar extends StatelessWidget {
  const _MoveBar(this.review, {required this.moving, required this.onMove});

  final ReviewController review;
  final bool moving;
  final VoidCallback onMove;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineSoft)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: KitSpace.screen,
            vertical: KitSpace.s,
          ),
          child: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[review, review.ticks]),
            builder: (context, _) {
              final count = review.tickedCount;
              return OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: KitSpace.m,
                overflowSpacing: KitSpace.s,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        text.reviewPicked(count, text.number(count)),
                        style: KitType.label,
                      ),
                      if (count > 0)
                        Text(
                          text.size(review.tickedBytes),
                          style: KitType.small.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  KitButton(
                    label: text.reviewMove,
                    wide: KitType.isLarge(context),
                    busy: moving,
                    onPressed: review.isLoading || count == 0 ? null : onMove,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
