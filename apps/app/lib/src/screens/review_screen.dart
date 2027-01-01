import 'dart:async';
import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/more_like_these.dart';
import '../state/one_move.dart';
import '../state/own_pile.dart';
import '../state/review_controller.dart';
import '../state/scan_controller.dart';
import '../state/swipe_session.dart';
import '../widgets/large_view.dart';
import '../widgets/lens_flight.dart';
import '../widgets/more_like_these_line.dart';
import '../widgets/thumbnail.dart';
import '../words.dart';
import 'done_screen.dart';
import 'swipe_screen.dart';

/// One shelf, or the person's videos, screenshots or posters, in a grid to
/// tick.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    required Shelf this.shelf,
    this.tickLookGroups = ReviewController.tickLookGroupsByDefault,
    this.priceSquare = priceSquareByDefault,
    this.only,
    super.key,
  }) : everything = false,
       screenshots = false,
       posters = false,
       news = false,
       greetings = false,
       own = null,
       top = null;

  /// The person's videos, largest first. Only for an engine that is also a
  /// [VideoApi], once the person has let the app see them.
  const ReviewScreen.videos({this.top, super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      screenshots = false,
      posters = false,
      news = false,
      greetings = false,
      everything = false,
      own = null,
      priceSquare = priceSquareByDefault;

  /// Only the videos that look like greetings. Nothing is ticked in advance.
  const ReviewScreen.videoGreetings({super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      screenshots = false,
      posters = false,
      news = false,
      greetings = true,
      everything = false,
      own = null,
      priceSquare = priceSquareByDefault,
      top = null;

  /// The screenshots that are on no shelf, by year. Only for an engine that is
  /// also a [ScreenshotApi].
  const ReviewScreen.screenshots({super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      screenshots = true,
      posters = false,
      news = false,
      greetings = false,
      everything = false,
      own = null,
      priceSquare = priceSquareByDefault,
      top = null;

  /// Posters and announcements whose day has passed, by year. Only for an
  /// engine that is also a [PosterApi].
  const ReviewScreen.posters({super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      screenshots = false,
      posters = true,
      news = false,
      greetings = false,
      everything = false,
      own = null,
      priceSquare = priceSquareByDefault,
      top = null;

  /// News, tips and messages from chats that came more than a month ago, by
  /// year (C51). Only for an engine that is also a [NewsApi].
  const ReviewScreen.news({super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      screenshots = false,
      posters = false,
      news = true,
      greetings = false,
      everything = false,
      own = null,
      priceSquare = priceSquareByDefault,
      top = null;

  /// What is ticked on all shelves together, to look through before it moves.
  const ReviewScreen.everything({super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      everything = true,
      own = null,
      priceSquare = priceSquareByDefault,
      screenshots = false,
      posters = false,
      news = false,
      greetings = false,
      top = null;

  /// Several shots of one moment, from the person's own camera. Only for an
  /// engine that is also an [OwnPhotosApi], as the next one.
  const ReviewScreen.alike({super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      screenshots = false,
      posters = false,
      news = false,
      greetings = false,
      everything = false,
      own = OwnPile.alike,
      priceSquare = priceSquareByDefault,
      top = null;

  /// The person's own photos that are blurred or dark, by year.
  const ReviewScreen.blurred({super.key})
    : shelf = null,
      only = null,
      tickLookGroups = false,
      screenshots = false,
      posters = false,
      news = false,
      greetings = false,
      everything = false,
      own = OwnPile.blurred,
      priceSquare = priceSquareByDefault,
      top = null;

  /// Whether the way to everything at once is the twelfth square of the grid
  /// instead of the line under the button. The owner sees both as pictures
  /// (B77); this is the only place to change.
  static const bool priceSquareByDefault = false;

  final bool priceSquare;

  /// Null for videos, screenshots, posters, news and all shelves together.
  final Shelf? shelf;

  /// The one group to show, on Take a look only. Null for all of them.
  final LookGroup? only;

  final bool everything;

  /// Whether the surer groups on Take a look have "Tick all".
  final bool tickLookGroups;

  final bool screenshots;
  final bool posters;
  final bool news;
  final bool greetings;

  /// Null everywhere but among the person's own photos.
  final OwnPile Function(OwnPhotosApi photos)? own;

  /// Stands above the grid. Only among all videos.
  final Widget? top;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final ReviewController _review = switch (widget.shelf) {
    final Shelf shelf => ReviewController(
      AppScope.of(context).engine,
      shelf,
      binLog: AppScope.of(context).binLog,
      tickLookGroups: widget.tickLookGroups,
      only: widget.only,
    ),
    null when widget.everything => ReviewController.everything(
      AppScope.of(context).engine,
      binLog: AppScope.of(context).binLog,
    ),
    null when widget.own != null => ReviewController.own(
      AppScope.of(context).engine,
      widget.own!(AppScope.of(context).engine as OwnPhotosApi),
      binLog: AppScope.of(context).binLog,
    ),
    null when widget.screenshots => ReviewController.screenshots(
      AppScope.of(context).engine,
      AppScope.of(context).engine as ScreenshotApi,
      binLog: AppScope.of(context).binLog,
    ),
    null when widget.posters => ReviewController.posters(
      AppScope.of(context).engine,
      AppScope.of(context).engine as PosterApi,
      binLog: AppScope.of(context).binLog,
    ),
    null when widget.news => ReviewController.news(
      AppScope.of(context).engine,
      AppScope.of(context).engine as NewsApi,
      binLog: AppScope.of(context).binLog,
    ),
    null when widget.greetings => ReviewController.videoGreetings(
      AppScope.of(context).engine,
      AppScope.of(context).engine as VideoApi,
      binLog: AppScope.of(context).binLog,
    ),
    null => ReviewController.videos(
      AppScope.of(context).engine,
      AppScope.of(context).engine as VideoApi,
      binLog: AppScope.of(context).binLog,
    ),
  };

  /// Those of the same kind on Take a look.
  late final MoreLikeThese? _more = MoreLikeThese.of(
    widget.shelf,
    AppScope.of(context).engine,
    _scan,
  );

  /// Null until the store has answered.
  ProStatus? _status;
  late final StreamSubscription<ProStatus> _watching;

  /// Asked for once, and only when a price is needed.
  String? _price;
  bool _askedPrice = false;

  /// What has moved in rounds and was not on Done yet.
  final List<String> _movedSoFar = <String>[];
  final List<String> _failedSoFar = <String>[];
  int _bytesSoFar = 0;

  /// The person has said yes to the first round here. For the next ones the
  /// phone's own question is enough.
  bool _saidYes = false;

  /// From the first press until everything is decided. No tick changes
  /// meanwhile: the phone may already have been asked about that image, and its
  /// question takes a moment to appear (B81).
  bool _asking = false;

  /// The phone is at work, and the button shows it.
  bool _moving = false;

  /// With thousands of images the last look before our question can take seconds
  /// (B82). After this long the button shows that something happens.
  static const Duration _shownAfter = Duration(milliseconds: 300);

  late final ScanController _scan = AppScope.of(context).scan;

  /// How far the search was when the ticks were last compared with it.
  ScanStage? _stage;

  @override
  void initState() {
    super.initState();
    _stage = _scan.progress?.stage;
    _scan.addListener(_onSearch);
    _watching = AppScope.of(context).store.status().listen((status) {
      if (!mounted) return;
      setState(() => _status = status);
      unawaited(_askPrice());
    });
    unawaited(_open());
  }

  /// The most that goes in one move here, or null for everything.
  int? get _limit => OneMove.limit(
    _status ?? ProStatus.unknown,
    isFirst: _scan.beforeFirstClean,
  );

  Future<void> _askPrice() async {
    if (_askedPrice ||
        _status == null ||
        _status == ProStatus.pro ||
        _review.itemCount <= OneMove.free) {
      return;
    }
    _askedPrice = true;
    final store = AppScope.of(context).store;
    try {
      final offer = await store.offer();
      if (mounted) setState(() => _price = offer?.priceText);
    } on Exception {
      // The line then stands there without a price.
    }
  }

  @override
  void dispose() {
    _scan.removeListener(_onSearch);
    unawaited(_watching.cancel());
    _more?.dispose();
    _review.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final photo = AppScope.of(context).keptPhoto;
    await _review.load();
    // The search may have moved on while the shelf was read.
    if (mounted) _onSearch();
    if (mounted) unawaited(_askPrice());
    if (mounted) unawaited(_more?.read());
    // Done has one of the person's own photos. It is looked for now, so that
    // the phone has as long as the person looks through the shelf.
    if (mounted && _review.canPick && !_review.isEmpty) await photo.prepare();
  }

  /// The search has moved on and may have taken some ticks back.
  void _onSearch() {
    // Nothing was found yet when this page was opened.
    if (_review.isOwn &&
        _review.isEmpty &&
        !_review.isLoading &&
        !_review.hasFailed &&
        (_scan.hasOwn(alike: _review.isAlike))) {
      unawaited(_review.load());
      return;
    }
    final stage = _scan.progress?.stage;
    if (stage == _stage || _review.isLoading) return;
    _stage = stage;
    unawaited(_checkTicks());
  }

  /// False when the engine could not say which ticks still hold.
  Future<bool> _checkTicks() async {
    try {
      await _review.checkTicks();
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> _move() async {
    if (_asking) return;
    setState(() => _asking = true);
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
    _status ??= await scope.store.status().first;
    if (!mounted) return;
    final isFirst = _scan.beforeFirstClean;
    final limit = _limit;
    // The person is asked only about ticks that still hold.
    final slow = Timer(_shownAfter, () {
      if (mounted) setState(() => _moving = true);
    });
    final isSure = await _checkTicks();
    slow.cancel();
    if (!mounted) return;
    // It rests while our question is open.
    if (_moving) setState(() => _moving = false);
    final asked = _review.nextMove(limit);
    if (!isSure || asked.isEmpty) {
      _say(text.moveCancelled);
      return;
    }
    final videos = _review.isVideos;
    final notMoved = videos ? text.videosNotMoved : text.someFailed;
    final isNextRound = _saidYes && limit != null && asked.length <= limit;
    final yes =
        isNextRound ||
        await showKitSheet<bool>(
              context,
              title: (videos ? text.videosConfirmTitle : text.confirmTitle)(
                asked.length,
                text.number(asked.length),
              ),
              message: <String>[
                text.confirmBody(asked.length),
                if (asked.length < _review.tickedCount) text.confirmRest,
                // Apple does not tell apps which images are in a shared library.
                if (defaultTargetPlatform == TargetPlatform.iOS)
                  text.confirmShared,
              ].join('\n\n'),
              child: Text(
                text.confirmSize(text.size(_review.bytesOf(asked))),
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
            ) ==
            true;
    if (!yes || !mounted) return;
    // Only a round that moved lets the next one go without our question: after a
    // no in the phone's own box it comes again.
    _saidYes = false;
    setState(() => _moving = true);
    // The search may have gone on while the question was open.
    final isStillSure = await _checkTicks();
    if (!mounted) return;
    final ids = asked.where(_review.isTicked).toList();
    if (!isStillSure || ids.isEmpty) {
      _say(text.moveCancelled);
      return;
    }
    await scope.binLog.asking(ids, videos: videos);
    final BinResult result;
    try {
      result = await scope.engine.moveToBin(ids);
    } on Exception {
      KitTouch.failed();
      _say(notMoved(ids.length, text.number(ids.length)));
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
    if (result.changedIds.isNotEmpty) scope.keptPhoto.moved(result.changedIds);
    if (!mounted) return;
    if (result.changedIds.isEmpty) {
      final failed = result.failedIds.length;
      if (result.cancelledByPerson || failed == 0) {
        _say(text.moveCancelled);
      } else {
        KitTouch.failed();
        _say(notMoved(failed, text.number(failed)));
        // They may be gone for good, and would then be first in line for ever.
        if (_review.tickedIds.any((id) => !open.contains(id))) {
          _review.afterMove(moved: const <String>[], failed: open);
        }
      }
      return;
    }
    _saidYes = true;
    KitTouch.done();
    unawaited(scope.scan.firstCleanDone());
    _movedSoFar.addAll(result.changedIds);
    _failedSoFar.addAll(result.failedIds);
    _bytesSoFar += result.bytes;
    final gone = <String>{...result.changedIds, ...result.failedIds};
    final more = _review.tickedIds.any((id) => !gone.contains(id));
    void after() =>
        _review.afterMove(moved: result.changedIds, failed: result.failedIds);
    // The next ones are ready here, and one tap goes on. Only the first clean
    // stops at Done, which says how it goes on from there.
    if (more && !isFirst) {
      after();
      if (result.failedIds.isNotEmpty) {
        final failed = result.failedIds.length;
        _say(notMoved(failed, text.number(failed)));
      }
      // The second half of a double tap must not begin the next round.
      await Future<void>.delayed(_betweenRounds);
      return;
    }
    final all = BinResult(
      changedIds: List<String>.of(_movedSoFar),
      failedIds: List<String>.of(_failedSoFar),
      bytes: _bytesSoFar,
    );
    _movedSoFar.clear();
    _failedSoFar.clear();
    _bytesSoFar = 0;
    // The moved images will fly from here into the lens on Done (C42).
    if (!KitStill.of(context)) {
      LensFlight.prepare(LensFlight.placesOf(context, result.changedIds));
    }
    if (more) {
      unawaited(
        navigator.pushNamed(
          Routes.done,
          arguments: Moved(all, from: widget.shelf, videos: videos, more: true),
        ),
      );
      after();
      return;
    }
    unawaited(
      navigator.pushReplacementNamed(
        Routes.done,
        arguments: Moved(all, from: widget.shelf, videos: videos),
      ),
    );
  }

  void _say(String message) {
    if (!mounted) return;
    // Pressing Move again shows the message anew, not a second one after it.
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            // Any larger, and a long message does not fit above the Move bar of
            // a small phone.
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.7),
          ),
        ),
      );
  }

  /// What the person decides to keep there is kept once they leave it, so that
  /// a slip can be undone.
  Future<void> _enlarge(Finding finding) async {
    final keep = ValueNotifier<bool>(false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => LargeView(finding, review: _review, keep: keep),
      ),
    );
    if (keep.value) await _review.keep(<String>[finding.item.id]);
  }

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

  void _openPro() => unawaited(Navigator.of(context).pushNamed(Routes.pro));

  /// "All 342 at once", with the price once the store has said it.
  String _allAtOnce(AppText text, String total) => switch (_price) {
    final String price => text.moveAllFor(total, price),
    null => text.moveAllPro(total),
  };

  /// Nothing is offered before it is known who has Pro.
  bool get _hasLine =>
      !widget.priceSquare && _status != null && _status != ProStatus.pro;

  static const Duration _betweenRounds = Duration(milliseconds: 400);

  /// Where a line more below the button would leave the images no height: a
  /// phone on its side, and a small one with large letters. It stands above
  /// the images there.
  static bool _isLow(BuildContext context) =>
      KitSpace.isSideways(context) ||
      KitType.isLarge(context) && MediaQuery.sizeOf(context).height < 700;

  bool _hasSquare(ReviewGroup group) =>
      widget.priceSquare &&
      _status != null &&
      _status != ProStatus.pro &&
      _review.canPick &&
      identical(group, _review.groups.first) &&
      group.items.length > OneMove.free;

  /// The twelfth square of the grid: after eleven images the way to all.
  Widget _square() => ListenableBuilder(
    listenable: _review.ticks,
    builder: (context, _) {
      final text = AppText.of(context);
      return _PriceSquare(
        _allAtOnce(text, text.number(_review.tickedCount)),
        onTap: _openPro,
      );
    },
  );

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
                child: Text(_review.title(text)),
              ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListenableBuilder(
          listenable: _review,
          builder: (context, _) => AbsorbPointer(
            absorbing: _asking,
            child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: KitPageWidth(
                    // Words start where the images do. A shelf without images
                    // has its note in the middle.
                    alignment: _review.isEmpty
                        ? Alignment.topCenter
                        : AlignmentDirectional.topStart,
                    child: _Top(_review, scan: _scan),
                  ),
                ),
                if (_limit case final int limit
                    when _hasLine &&
                        _isLow(context) &&
                        _review.canPick &&
                        _review.itemCount > limit)
                  SliverToBoxAdapter(
                    child: KitPageWidth(
                      alignment: AlignmentDirectional.topStart,
                      child: _AllAtOnce(
                        _review,
                        limit: limit,
                        words: _allAtOnce,
                        onTap: _openPro,
                      ),
                    ),
                  ),
                if (widget.top case final Widget top when !_review.isEmpty)
                  SliverToBoxAdapter(
                    child: KitPageWidth(
                      alignment: AlignmentDirectional.topStart,
                      child: top,
                    ),
                  ),
                if (widget.shelf == Shelf.notSure && !_review.isLoading)
                  SliverToBoxAdapter(
                    child: KitPageWidth(
                      alignment: AlignmentDirectional.topStart,
                      child: _OneByOne(_review, onStart: _swipe),
                    ),
                  ),
                if (_review.isAlike)
                  // There can be thousands, so each is built when it is near.
                  SliverList.builder(
                    itemCount: _review.groups.length,
                    itemBuilder: (context, i) => _Moment(
                      _review.groups[i],
                      key: ObjectKey(_review.groups[i].items.first),
                      review: _review,
                      onEnlarge: _enlarge,
                    ),
                  )
                else
                  for (final group in _review.groups) ...<Widget>[
                    if (_review.canPick)
                      SliverToBoxAdapter(
                        child: _GroupHead(group, review: _review),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KitSpace.xs,
                      ),
                      sliver: SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 140,
                              mainAxisSpacing: KitSpace.xs,
                              crossAxisSpacing: KitSpace.xs,
                            ),
                        itemCount:
                            group.items.length + (_hasSquare(group) ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (_hasSquare(group)) {
                            if (i == OneMove.free) return _square();
                            if (i > OneMove.free) i--;
                          }
                          return _ReviewTile(
                            group.items[i],
                            key: ValueKey<String>(group.items[i].item.id),
                            review: _review,
                            onEnlarge: _enlarge,
                          );
                        },
                      ),
                    ),
                  ],
                if (_more case final MoreLikeThese more
                    when !_review.isLoading && !_review.isEmpty)
                  SliverToBoxAdapter(
                    child: KitPageWidth(
                      alignment: AlignmentDirectional.topStart,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          KitSpace.screen,
                          KitSpace.m,
                          KitSpace.screen,
                          0,
                        ),
                        child: MoreLikeTheseLine(more),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(height: KitSpace.pageEnd(context)),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _review.canPick
          ? ListenableBuilder(
              listenable: _review,
              // An empty shelf has nothing to tick or move.
              builder: (context, _) => _review.isEmpty && !_review.isLoading
                  ? const SizedBox.shrink()
                  : _MoveBar(
                      _review,
                      moving: _moving,
                      onMove: _move,
                      limit: _limit,
                      // Nothing is offered before it is known who has Pro.
                      all: _hasLine && !_isLow(context) ? _allAtOnce : null,
                      onAll: _openPro,
                    ),
            )
          : null,
    );
  }
}

extension on ReviewController {
  String title(AppText text) => switch (shelf) {
    final Shelf shelf => text.shelf(shelf),
    null when isEverything => text.allTitle,
    null when isScreenshots => text.screenshotsTitle,
    null when isPosters => text.postersTitle,
    null when isAlike => text.alikeTitle,
    null when isBlurred => text.blurredTitle,
    null when isNews => text.newsTitle,
    null when isGreetings => text.videosGreetings,
    null => text.videosTitle,
  };
}

/// What this shelf is about and how to use it, or why it is empty.
class _Top extends StatelessWidget {
  const _Top(this.review, {required this.scan});

  final ReviewController review;
  final ScanController scan;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final shelf = review.shelf;
    final videos = review.isVideos;
    final note = shelf != null
        ? text.shelfNote(shelf)
        : review.isEverything
        ? text.allNote
        : review.isGreetings
        ? text.videosGreetingsNote
        : videos
        ? text.videosNote
        : review.isPosters
        ? text.postersNote
        : review.isAlike
        ? text.alikeNote
        : review.isBlurred
        ? text.blurredNote
        : review.isNews
        ? text.newsNote
        : text.screenshotsNote;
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
            KitHeading(
              ofScreen: true,
              child: Text(review.title(text), style: KitType.heading),
            ),
          if (note != null && !(shelf == null && review.isEmpty))
            Text(note, style: KitType.label),
          if (review.isOwn) _StillLooking(scan),
          if (shelf == Shelf.notSure && review.hasTickAll)
            Text(text.notSureTickNote, style: KitType.body),
          if (review.hasFailed && review.isEmpty)
            CalmNote(
              icon: Icons.refresh_rounded,
              title: videos ? text.videosFailed : text.scanFailed,
              message: text.calmNothingChanged,
              action: KitButton(label: text.tryAgain, onPressed: review.load),
            )
          else if (review.hasFailed) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: Text(
                videos ? text.videosFailed : text.scanFailed,
                style: KitType.body,
              ),
            ),
            KitButton(label: text.tryAgain, onPressed: review.load),
          ] else if (!review.isEmpty)
            Text(
              videos
                  ? text.videosHint
                  : review.canPick
                  ? text.reviewHint
                  : text.reviewHintProtected,
              style: muted,
            )
          else if (!review.isLoading)
            CalmNote(
              icon: videos
                  ? Icons.video_library_outlined
                  : Icons.photo_library_outlined,
              title: videos ? text.videosNone : text.reviewEmpty,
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

/// How far the look at the person's own photos is. The page itself never grows
/// under a finger.
class _StillLooking extends StatelessWidget {
  const _StillLooking(this.scan);

  final ScanController scan;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: scan,
    builder: (context, _) {
      final text = AppText.of(context);
      return switch (scan.ownLook) {
        null => const SizedBox.shrink(),
        OwnPhotosLook(:final done, :final total) => Text(
          text.ownLookingFar(text.number(done), text.number(total)),
          style: KitType.body,
        ),
      };
    },
  );
}

/// The way into [SwipeScreen]. It rests while nothing is undecided, but stays
/// in its place, because the images below must not move when one is ticked.
class _OneByOne extends StatelessWidget {
  const _OneByOne(this.review, {required this.onStart});

  final ReviewController review;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    if (review.allKept) return const SizedBox.shrink();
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
          ListenableBuilder(
            listenable: review.ticks,
            builder: (context, _) => KitButton(
              label: text.swipeStart,
              kind: KitButtonKind.secondary,
              onPressed: review.undecided.isEmpty ? null : onStart,
            ),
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
    );
  }
}

/// The festival's name, the year or what the app believes, where there is one, and one button for all
/// its ticks.
///
/// Its height is the same whatever is ticked. Otherwise the images below would
/// move under the finger, and a quick second tap would tick the wrong one.
class _GroupHead extends StatelessWidget {
  const _GroupHead(this.group, {required this.review});

  final ReviewGroup group;
  final ReviewController review;

  bool get _named =>
      review.shelf == Shelf.festivals ||
      group.shelf != null ||
      group.year != null ||
      group.isMoment ||
      switch (group.look) {
        null => false,
        // With nothing surer above it, it is simply this shelf.
        LookGroup.rest => !identical(review.groups.first, group),
        _ => true,
      };

  String _title(AppText text) => switch (group.look) {
    LookGroup.greetings => text.shelfGoodMorning,
    LookGroup.wishes => text.reviewWishes,
    LookGroup.sayings => text.shelfQuotes,
    LookGroup.person => text.reviewPerhapsPerson,
    LookGroup.rest => text.reviewOthers,
    LookGroup.unread => text.reviewUnreadCards,
    null when group.shelf != null => text.shelf(group.shelf!),
    null when group.isMoment => text.date(group.items.first.item.addedAt),
    null =>
      group.year == null ? text.festival(group.festivalKey) : '${group.year}',
  };

  /// No button for many where somebody may be on the images, or where nobody
  /// could read the writing.
  bool get _hasButton => switch (group.look) {
    LookGroup.person || LookGroup.unread => false,
    _ => group.items.any(review.canTick),
  };

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final large = KitType.isLarge(context);
    return ListenableBuilder(
      listenable: review.ticks,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            KitSpace.screen,
            KitSpace.s,
            KitSpace.m,
            KitSpace.s,
          ),
          child: LayoutBuilder(
            builder: (context, space) {
              final button = _hasButton ? _allTicks(text, large: large) : null;
              if (!_named) {
                return Align(
                  alignment: AlignmentDirectional.centerEnd,
                  heightFactor: 1,
                  child: button,
                );
              }
              final name = _name(context, text);
              if (large ||
                  button != null &&
                      (group.look != null ||
                          group.shelf != null ||
                          group.isMoment) &&
                      !_wordsFit(context, text, space.maxWidth / 2)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[name, ?button],
                );
              }
              return Row(
                spacing: KitSpace.s,
                children: <Widget>[
                  Expanded(child: name),
                  if (button != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: space.maxWidth / 2),
                      child: button,
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// Whether each word of the title fits beside the button, which takes up to
  /// [half] of the line. Otherwise the button goes below, whatever is ticked.
  bool _wordsFit(BuildContext context, AppText text, double half) {
    final painter = TextPainter(
      text: TextSpan(
        text: _title(text),
        style: DefaultTextStyle.of(context).style.merge(KitType.heading),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final widest = painter.minIntrinsicWidth;
    painter.dispose();
    return widest <= half - KitSpace.s;
  }

  Widget _name(BuildContext context, AppText text) {
    final count = group.items.length;
    final bytes = group.items.fold(0, (sum, f) => sum + f.item.bytes);
    // In Hindi the two lines touch, and the lower one would be read first.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            sortKey: const OrdinalSortKey(0),
            child: KitHeading(
              child: Text(_title(text), style: KitType.heading),
            ),
          ),
          Semantics(
            sortKey: const OrdinalSortKey(1),
            child: Text(
              (group.year == null || review.isBlurred
                  ? text.scanFound
                  : review.isPosters
                  ? text.postersFound
                  : review.isNews
                  ? text.scanFound
                  : text.screenshotsFound)(
                count,
                text.number(count),
                text.size(bytes),
              ),
              style: KitType.small.copyWith(
                color: KitColors.of(context).textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// With the festival's name or the year, because each has a button.
  String? _spoken(AppText text, String label) =>
      _named ? '$label. ${_title(text)}' : null;

  bool get _isWhole =>
      group.year != null ||
      group.isMoment ||
      review.isGreetings ||
      group.look != null;

  String _tickAll(AppText text) => group.isMoment
      ? text.alikeTickOthers
      : _isWhole
      ? text.screenshotsTickYear
      : text.reviewTickPicks;

  /// While the careful look for people goes on, one button says how many it can
  /// tick so far, and stands still once something is ticked. Otherwise it would
  /// change places with the other one under the finger.
  bool get _countsSoFar => group.look != null && review.isLooking;

  int? get _shown {
    final isTicked = review.hasTicks(group);
    if (_countsSoFar) {
      return isTicked
          ? 0
          : review.canTickWhole(group)
          ? 2
          : null;
    }
    // A year, or all greetings, with some ticks can still be ticked as a whole.
    if (review.canTickWhole(group)) return 1;
    if (isTicked) return 0;
    return review.hasPicks(group) ? 1 : null;
  }

  String _soFar(AppText text, int count) =>
      text.notSureTickSoFar(text.number(count));

  /// Always as large as the largest of its buttons, also when none of them has
  /// anything to do and none is shown.
  Widget _allTicks(AppText text, {required bool large}) => IndexedStack(
    index: _shown,
    alignment: large && _named
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.centerEnd,
    children: <Widget>[
      KitButton(
        label: text.reviewUntickAll,
        spoken: _spoken(text, text.reviewUntickAll),
        kind: KitButtonKind.quiet,
        wide: false,
        onPressed: () => review.untickAll(group),
      ),
      KitButton(
        label: _tickAll(text),
        spoken: _spoken(text, _tickAll(text)),
        kind: KitButtonKind.quiet,
        wide: false,
        onPressed: () =>
            _isWhole ? review.tickWhole(group) : review.tickPicks(group),
      ),
      if (group.look?.mayTickWhole ?? false) ...<Widget>[
        KitButton(
          label: _soFar(text, review.countInOneTap(group)),
          spoken: _spoken(text, _soFar(text, review.countInOneTap(group))),
          kind: KitButtonKind.quiet,
          wide: false,
          onPressed: () => review.tickWhole(group),
        ),
        // Never shown. It keeps the place for the largest number.
        KitButton(
          label: _soFar(text, group.items.length),
          kind: KitButtonKind.quiet,
          wide: false,
          onPressed: null,
        ),
      ],
    ],
  );
}

/// Several shots of one moment. The sharpest one is large, and says that we
/// would keep it.
class _Moment extends StatelessWidget {
  const _Moment(
    this.group, {
    required this.review,
    required this.onEnlarge,
    super.key,
  });

  final ReviewGroup group;
  final ReviewController review;
  final ValueChanged<Finding> onEnlarge;

  static const double _gap = KitSpace.xs;

  @override
  Widget build(BuildContext context) {
    Widget tile(Finding finding, double side, {bool keep = false}) =>
        SizedBox.square(
          dimension: side,
          child: _ReviewTile(
            finding,
            key: ValueKey<String>(finding.item.id),
            review: review,
            keep: keep,
            onEnlarge: onEnlarge,
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _GroupHead(group, review: review),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: KitSpace.xs),
          child: LayoutBuilder(
            builder: (context, room) {
              // As many as in the grids of the other pages.
              final columns = math.max(3, (room.maxWidth / 140).ceil());
              final side = ((room.maxWidth + _gap) / columns - _gap)
                  .floorToDouble();
              final [first, ...others] = group.items;
              final beside = 2 * (columns - 2);
              Widget some(Iterable<Finding> those) => Wrap(
                spacing: _gap,
                runSpacing: _gap,
                children: <Widget>[for (final one in those) tile(one, side)],
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _gap,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: _gap,
                    children: <Widget>[
                      tile(first, 2 * side + _gap, keep: true),
                      Expanded(child: some(others.take(beside))),
                    ],
                  ),
                  if (others.length > beside) some(others.skip(beside)),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: KitSpace.m),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile(
    this.finding, {
    required this.review,
    required this.onEnlarge,
    this.keep = false,
    super.key,
  });

  /// The one of its moment that we would keep.
  final bool keep;

  final Finding finding;
  final ReviewController review;
  final ValueChanged<Finding> onEnlarge;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final id = finding.item.id;
    // The camera's guard says nothing where all are from the camera.
    final guards = review.isOwn
        ? finding.guards.where((g) => g != Guard.takenWithCamera)
        : finding.guards;
    final stays = guards.isNotEmpty || finding.isBestCopy || keep;
    final video = finding.item.isVideo;
    final times = review.timesHere(finding);
    // Videos are shown largest first, so their size matters.
    final sign = video
        ? text.size(finding.item.bytes)
        : times == null
        ? keep
              ? text.alikeKeep
              : null
        : text.reviewTimes(text.number(times));
    final label = <String>[
      text.spoken(finding.item),
      if (!keep) ?sign,
      if (finding.isBestCopy) text.whyBestCopy,
      if (keep) text.alikeKeep,
      for (final guard in guards)
        text.guardThere(guard, onPrint: review.isPosters || review.isNews),
    ].join('. ');
    final picture = sign == null
        ? Thumbnail(id)
        : Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Thumbnail(id),
              PositionedDirectional(
                top: KitSpace.xs,
                start: KitSpace.xs,
                // Never under the tick, also in large letters.
                end: ImageTile.tickRoom,
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: FittedBox(fit: BoxFit.scaleDown, child: _Sign(sign)),
                ),
              ),
            ],
          );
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
        onTap: review.canTick(finding) ? () => review.toggle(id) : null,
        // Where nothing can be ticked, a tap does the same.
        onHold: () => onEnlarge(finding),
        holdLabel: text.reviewEnlarge,
      ),
    );
  }
}

/// A video's size, or how often an image is there, on its picture. On its own
/// dark ground, so that it can be read on any picture.
class _Sign extends StatelessWidget {
  const _Sign(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xD9000000),
        borderRadius: KitShape.picture,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: KitSpace.xs,
          vertical: 2,
        ),
        child: Text(
          words,
          style: KitType.small.copyWith(color: const Color(0xFFFFFFFF)),
          // A small picture has room for a short line only.
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.5),
          maxLines: 1,
        ),
      ),
    ),
  );
}

/// The one quiet line about moving everything at once. It keeps its room, so
/// that a tap never moves the images.
class _AllAtOnce extends StatelessWidget {
  const _AllAtOnce(
    this.review, {
    required this.limit,
    required this.words,
    required this.onTap,
  });

  final ReviewController review;
  final int limit;
  final String Function(AppText text, String total) words;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final most = text.number(review.itemCount).replaceAll(RegExp('[0-9]'), '8');
    return ListenableBuilder(
      listenable: review.ticks,
      builder: (context, _) {
        final count = review.tickedCount;
        return Visibility(
          visible: review.countInMove(limit) < count,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          // Not as wide as a tablet.
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: KitSpace.page),
              child: KitButton(
                label: words(text, text.number(count)),
                room: <String>[words(text, most)],
                kind: KitButtonKind.quiet,
                low: true,
                onPressed: onTap,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// How many are ticked, how large they are, and the one button.
class _MoveBar extends StatelessWidget {
  const _MoveBar(
    this.review, {
    required this.moving,
    required this.onMove,
    required this.limit,
    required this.all,
    required this.onAll,
  });

  final ReviewController review;
  final bool moving;
  final VoidCallback onMove;

  /// The most that goes in one move, or null for everything.
  final int? limit;

  /// The quiet line about moving them all at once. Null without one.
  final String Function(AppText text, String total)? all;
  final VoidCallback onAll;

  /// More can be ticked here than goes in one move.
  bool get _isLimited => limit != null && review.itemCount > limit!;

  /// The longest words that the button can have here.
  String _longest(AppText text) {
    final most = text.number(review.itemCount).replaceAll(_digit, '8');
    return text.moveSome(most, most);
  }

  static final RegExp _digit = RegExp('[0-9]');

  String _picked(AppText text, int count) => (review.isVideos
      ? text.videosPicked
      : text.reviewPicked)(count, text.number(count));

  /// Up to this much smaller, the count looks no different.
  static const double _least = 0.9;

  /// "Move 11 of 342" is longer and names the count itself.
  static const double _leastBesideSome = 0.7;

  /// Whether the button fits beside the count, whatever is ticked.
  bool _fits(BuildContext context, double room) {
    final text = AppText.of(context);
    final style = DefaultTextStyle.of(context).style
        .merge(KitType.label)
        .copyWith(
          fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
        );
    double width(String words) {
      final painter = TextPainter(
        text: TextSpan(text: words, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final count = math.max(
      width(_picked(text, 0)),
      width(_picked(text, review.itemCount).replaceAll(_digit, '8')),
    );
    final button =
        math.max(
          width(text.reviewMove),
          _isLimited ? width(_longest(text)) : 0,
        ) +
        2 * KitSpace.l;
    final least = _isLimited ? _leastBesideSome : _least;
    return count * least + KitSpace.m + button <= room;
  }

  Widget _count(BuildContext context, String picked, String? size) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(picked, style: KitType.label),
      if (size != null)
        Text(
          size,
          style: KitType.small.copyWith(color: KitColors.of(context).textMuted),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) =>
      KitBarText(child: Builder(builder: _bar));

  Widget _bar(BuildContext context) {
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
            builder: (context, _) => LayoutBuilder(
              builder: (context, room) {
                final count = review.tickedCount;
                final next = review.countInMove(limit);
                // On a phone on its side the button stands beside the count, or
                // the bar leaves no room for a message above it.
                final below =
                    !KitSpace.isSideways(context) &&
                    MediaQuery.sizeOf(context).width < 600 &&
                    (KitType.isLarge(context) ||
                        !_fits(context, room.maxWidth));
                final counted =
                    // As large as with nothing and with everything ticked, so
                    // that a tap never changes the height of the bar and with
                    // it the place of the images.
                    IndexedStack(
                      index: 2,
                      alignment: AlignmentDirectional.centerStart,
                      children: <Widget>[
                        for (final most in <int>[0, review.itemCount])
                          _count(
                            context,
                            // The widest digit stands for every digit.
                            _picked(text, most).replaceAll(_digit, '8'),
                            '',
                          ),
                        // Read out as one sentence each time it changes, as
                        // nobody can hear the bar change otherwise.
                        MergeSemantics(
                          child: Semantics(
                            liveRegion: true,
                            child: _count(
                              context,
                              _picked(text, count),
                              count > 0 ? text.size(review.tickedBytes) : null,
                            ),
                          ),
                        ),
                      ],
                    );
                final button = KitButton(
                  label: next < count
                      ? text.moveSome(text.number(next), text.number(count))
                      : text.reviewMove,
                  // As large whatever is ticked.
                  room: <String>[
                    if (_isLimited) ...<String>[
                      text.reviewMove,
                      _longest(text),
                    ],
                  ],
                  wide: below,
                  busy: moving,
                  onPressed: review.isLoading || count == 0 ? null : onMove,
                );
                final bar = below
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: KitSpace.s,
                        children: <Widget>[counted, button],
                      )
                    : Row(
                        spacing: KitSpace.m,
                        children: <Widget>[
                          Expanded(
                            // On the narrowest phones a little smaller, so that
                            // the button stays beside it.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: counted,
                            ),
                          ),
                          button,
                        ],
                      );
                final all = this.all;
                if (all == null || !_isLimited) return bar;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    bar,
                    _AllAtOnce(
                      review,
                      limit: limit!,
                      words: all,
                      onTap: moving ? null : onAll,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The way to everything at once, as the twelfth square of the grid.
class _PriceSquare extends StatelessWidget {
  const _PriceSquare(this.words, {required this.onTap});

  final String words;
  final VoidCallback onTap;

  /// The gold of the icon, and letters that can be read on it.
  static const Color _gold = Color(0xFFFFC02F);
  static const Color _onGold = Color(0xFF3A2400);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: _gold,
      borderRadius: KitShape.picture,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(KitSpace.s),
          child: Center(
            child: Text(
              words,
              textAlign: TextAlign.center,
              style: KitType.small.copyWith(
                color: _onGold,
                fontWeight: FontWeight.w600,
              ),
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.2),
            ),
          ),
        ),
      ),
    ),
  );
}
