import 'dart:async';
import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/scan_controller.dart';
import '../state/search_notice_controller.dart';
import '../widgets/first_win.dart';
import '../widgets/more_list.dart';
import '../widgets/passing_pictures.dart';
import '../widgets/screen_on.dart';
import '../widgets/tell_me.dart';
import '../widgets/thumbnail.dart';
import '../words.dart';

/// Scan and reveal in one place: the shelves grow while the scan runs, and
/// the person can open one before it ends.
class ShelvesScreen extends StatefulWidget {
  const ShelvesScreen({super.key});

  @override
  State<ShelvesScreen> createState() => _ShelvesScreenState();
}

class _ShelvesScreenState extends State<ShelvesScreen> {
  late final EngineApi _engine = AppScope.of(context).engine;
  late final ScanController _scan = AppScope.of(context).scan;

  /// The lens of the search, for the pictures that pass into it.
  final GlobalKey _lens = GlobalKey(debugLabel: 'lens');
  late final AppLifecycleListener _lifecycle;

  /// Null until the phone has answered.
  PhotoAccess? _access;

  @override
  void initState() {
    super.initState();
    // The person may have changed the access in the phone's settings.
    _lifecycle = AppLifecycleListener(onResume: _comeBack);
    // Not during the first build, because starting tells listeners at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_scan.open());
      unawaited(_checkAccess());
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// After hours the shelves are out of date. Then the person starts again, as
  /// when the phone had closed the app meanwhile.
  Future<void> _comeBack() async {
    if (!await _checkAccess() || !mounted || !_scan.isLongAgo) return;
    // On another screen it waits until the person returns, see [_open].
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      unawaited(Navigator.of(context).pushReplacementNamed(Routes.welcome));
    }
  }

  /// True when the app can still see photos. Otherwise goes back to asking.
  Future<bool> _checkAccess() async {
    final access = await _engine.access();
    if (!mounted) return false;
    final before = _access;
    setState(() => _access = access);
    if (access == PhotoAccess.full || access == PhotoAccess.selectedOnly) {
      if (before == PhotoAccess.selectedOnly && access == PhotoAccess.full) {
        _scan.lookAgain();
      }
      return true;
    }
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      unawaited(Navigator.of(context).pushReplacementNamed(Routes.permission));
    }
    return false;
  }

  Future<void> _continue() async {
    if (await _checkAccess()) _scan.start();
  }

  Future<void> _open(String route, [Object? arguments]) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (!mounted) return;
    // Items may have been moved or brought back in the meantime.
    unawaited(_scan.comeBack());
    unawaited(_comeBack());
  }

  /// The space between two shelves.
  static const double _gap = KitSpace.m;

  /// How wide a shelf is on a page of [width]: two stand beside each other on
  /// a tablet and on a phone lying on its side, one on a phone held upright.
  static double _shelfWidth(BuildContext context, double width) {
    final half = ((width - _gap) / 2).floorToDouble();
    final least = KitType.isLarge(context) ? 500 : 340;
    return half < least ? width : half;
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final onlySome = _access == PhotoAccess.selectedOnly;
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(text.shelvesTitle)),
        actions: <Widget>[
          // With its name, because a dustbin alone looks like "delete".
          TextButton.icon(
            onPressed: () => _open(Routes.bin),
            style: TextButton.styleFrom(
              foregroundColor: KitColors.of(context).text,
              padding: const EdgeInsets.symmetric(horizontal: KitSpace.s),
              minimumSize: const Size.square(KitSpace.touch),
            ),
            icon: const Icon(Icons.delete_outline, size: 24),
            label: Text(
              text.binTitle,
              // As far as the bar lets its title grow.
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.34),
            ),
          ),
          IconButton(
            onPressed: () => _open(Routes.settings),
            tooltip: text.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListenableBuilder(
          listenable: _scan,
          // At most eight shelves, so all are built. A lazy list would let
          // them arrive again each time they scroll into view.
          builder: (context, _) => ScreenOn(
            // While the search rests, a lit screen would only warm the phone
            // or empty its battery.
            when:
                _scan.isRunning &&
                _scan.progress?.rest == null &&
                (ModalRoute.isCurrentOf(context) ?? false),
            child: LayoutBuilder(
              builder: (context, space) => SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  KitSpace.screen,
                  KitSpace.s,
                  KitSpace.screen,
                  KitSpace.pageEnd(context),
                ),
                child: _page(
                  context,
                  onlySome: onlySome,
                  room: space.maxWidth - 2 * KitSpace.screen,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(
    BuildContext context, {
    required bool onlySome,
    required double room,
  }) {
    final text = AppText.of(context);
    const column = KitSpace.page - 2 * KitSpace.screen;
    final most = math.min(room, 2 * column + _gap);
    // With nothing found, the note about it stands in the middle.
    final two =
        _shelfWidth(context, most) < most &&
        (_scan.isRunning || _scan.shelves.isNotEmpty);
    final width = two ? most : math.min(room, column);
    return Center(
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: math.min(width, column),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Header(
                    _scan,
                    lens: _lens,
                    onlySome: onlySome,
                    onContinue: _continue,
                    onOpen: (shelf) => _open(Routes.review, shelf),
                    onSpace: () => _open(Routes.space),
                    onEverything: () => _open(Routes.everything),
                  ),
                  if (onlySome)
                    _OnlySomeNote(
                      // With nothing found, the note above says it already.
                      explain: _scan.isRunning || _scan.shelves.isNotEmpty,
                      onAllowAll: _engine.openSystemSettings,
                    ),
                ],
              ),
            ),
            SizedBox(
              height: !_scan.isRunning
                  ? KitSpace.l
                  // The buttons at the end of the progress have room of their
                  // own.
                  : AppScope.of(context).notice.exist
                  ? 0
                  : KitSpace.m,
            ),
            Builder(
              builder: (context) {
                final shelfWidth = two ? _shelfWidth(context, width) : width;
                final isOver = _scan.progress != null && !_scan.isRunning;
                Widget heading(String words) => SizedBox(
                  key: ValueKey<String>(words),
                  width: width,
                  child: KitHeading(child: Text(words, style: KitType.heading)),
                );
                Widget tile(ShelfSummary shelf) => SizedBox(
                  key: ValueKey<Shelf>(shelf.shelf),
                  width: shelfWidth,
                  child: KitArrive(child: _tile(text, shelf)),
                );
                // Photos from the camera are among those that are kept safe, so
                // once the search is over they stand with the person's own.
                bool isOwn(ShelfSummary s) =>
                    isOver && s.shelf == Shelf.protected;
                // One parent for all, so that no shelf arrives a second time
                // when the phone is turned.
                return Wrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  children: <Widget>[
                    if (isOver && _scan.hasForwards) heading(text.fromChats),
                    for (final shelf in _scan.shelves)
                      if (!isOwn(shelf)) tile(shelf),
                    // Once the search is over, so that it does not move down
                    // while shelves arrive.
                    if (isOver) ...<Widget>[
                      SizedBox(
                        key: const ValueKey<String>('more'),
                        width: shelfWidth,
                        child: MoreList(
                          // Of only some photos, the numbers would say nothing
                          // about the phone or a year.
                          places: onlySome ? null : _scan.places,
                          posters: _scan.posters,
                          newsTips: _scan.newsTips,
                          withYear:
                              !onlySome &&
                              _scan.progress?.stage == ScanStage.done,
                          onSpace: () => _open(Routes.space),
                          onPosters: () => _open(Routes.posters),
                          onNewsTips: () => _open(Routes.news),
                          onYear: (year) => _open(Routes.year, year),
                        ),
                      ),
                      heading(text.ownTitle),
                      for (final shelf in _scan.shelves)
                        if (isOwn(shelf)) tile(shelf),
                      SizedBox(
                        key: const ValueKey<String>('own'),
                        width: shelfWidth,
                        child: OwnList(
                          screenshots: _scan.screenshots,
                          photos: _scan.ownPhotos,
                          look: _scan.ownLook,
                          onVideos: () => _open(Routes.videos),
                          onScreenshots: () => _open(Routes.screenshots),
                          onAlike: () => _open(Routes.alike),
                          onBlurred: () => _open(Routes.blurred),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(AppText text, ShelfSummary shelf) => KitCountUp(
    shelf.count,
    builder: (context, count) => ShelfTile(
      title: text.shelf(shelf.shelf),
      detail: text.scanFound(count, text.number(count), text.size(shelf.bytes)),
      // While it grows, no shelf below may move away under a finger.
      detailRoom: <String>[
        if (_scan.isRunning)
          text.scanFound(88888, text.number(88888), text.size(88800000000)),
      ],
      note: text.shelfNote(shelf.shelf),
      news: switch (_scan.news(shelf.shelf)) {
        0 => null,
        final int news => text.shelfNews(text.number(news)),
      },
      pictures: <Widget>[
        for (final id in _pictures(context, _scan, shelf))
          Thumbnail(id, key: ValueKey<String>(id)),
      ],
      onTap: () => _open(Routes.review, shelf.shelf),
    ),
  );
}

/// New finds first, or always the same for people who want less movement.
List<String> _pictures(
  BuildContext context,
  ScanController scan,
  ShelfSummary shelf,
) => MediaQuery.disableAnimationsOf(context)
    ? shelf.coverIds
    : scan.pictures(shelf);

/// The first images to clear, what the scan is doing, and at the end what it found.
class _Header extends StatelessWidget {
  const _Header(
    this.scan, {
    required this.lens,
    required this.onlySome,
    required this.onContinue,
    required this.onOpen,
    required this.onSpace,
    required this.onEverything,
  });

  final ScanController scan;

  /// The lens of the search, which the passing pictures drop into.
  final GlobalKey lens;
  final bool onlySome;
  final VoidCallback onContinue;
  final ValueChanged<Shelf> onOpen;
  final VoidCallback onSpace;
  final VoidCallback onEverything;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final progress = scan.progress;
    final stage = progress?.stage;
    final failed = stage == ScanStage.failed;
    final running = scan.isRunning || progress == null;
    final first = scan.firstWin;
    final look = scan.firstLook;
    // Until one is ready, the finds of a shelf that may become it.
    final shown =
        first ??
        look ??
        scan.shelves.where((s) => s.tickedCount > 0).firstOrNull;
    final muted = KitType.body.copyWith(color: KitColors.of(context).textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // Less while there is a row of buttons more, so that the second shelf
      // stays in sight.
      spacing: running && AppScope.of(context).notice.exist
          ? KitSpace.s
          : KitSpace.m,
      children: <Widget>[
        if (first != null || running && scan.beforeFirstClean)
          FirstWin(
            ready: first,
            look: look,
            // Of only some photos, the number says nothing about the phone.
            places: onlySome ? null : scan.places,
            pictures: shown == null
                ? const <String>[]
                : _pictures(context, scan, shown),
            onOpen: onOpen,
            onSpace: onSpace,
            // Until the first shelf is there.
            passingInto: running && !scan.shelves.any((s) => s.count > 0)
                ? lens
                : null,
          ),
        // Whoever has cleaned before has no such card, and sees the search work
        // all the same.
        if (scan.isRunning && scan.afterFirstClean && scan.shelves.isEmpty)
          _Working(lens),
        if (first == null && scan.allNews > 0)
          _Large(scan.allNews, text.newSince(scan.allNews)),
        // Not beside what is new: each shelf says how many it holds.
        if (!running && scan.pickedCount > 0 && scan.allNews == 0)
          _Picked(scan, large: first == null),
        if (running)
          _Searching(scan, lens: lens)
        else if (failed && scan.shelves.isEmpty)
          CalmNote(
            icon: Icons.refresh_rounded,
            title: text.scanFailed,
            message: text.calmNothingChanged,
            action: KitButton(label: text.tryAgain, onPressed: onContinue),
          )
        else if (failed || stage == ScanStage.cancelled) ...<Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              failed ? text.scanFailed : text.scanStopped,
              style: KitType.body,
            ),
          ),
          KitButton(
            label: failed ? text.tryAgain : text.scanContinue,
            onPressed: onContinue,
          ),
        ] else if (!scan.hasForwards)
          CalmNote(
            icon: Icons.photo_library_outlined,
            title: onlySome ? text.nothingFoundSelected : text.nothingFound,
            message: onlySome || scan.sawNothing ? null : text.calmGalleryClean,
            // With only some photos shared, the note below has the next step.
            action: onlySome
                ? null
                : KitButton(
                    label: text.calmLookAgain,
                    kind: KitButtonKind.secondary,
                    onPressed: onContinue,
                  ),
          )
        else
          Semantics(
            liveRegion: true,
            child: scan.pickedCount > 0
                ? Text(text.scanNothingMoves, style: muted)
                : Text(text.scanNothingPicked, style: KitType.heading),
          ),
        // With one shelf there is nothing to put together.
        if (!running && scan.shelves.where((s) => s.tickedCount > 0).length > 1)
          _Everything(
            count: scan.pickedCount,
            besideFirst: first != null,
            onOpen: onEverything,
          ),
      ],
    );
  }
}

/// How far the search is, or why it rests, with Stop beside it, so that the
/// shelves start high. The way to be told when it is done stands there too.
class _Searching extends StatefulWidget {
  const _Searching(this.scan, {required this.lens});

  final ScanController scan;
  final GlobalKey lens;

  @override
  State<_Searching> createState() => _SearchingState();
}

class _SearchingState extends State<_Searching> {
  /// No taller than the bar with its line, so that nothing moves for it and
  /// the bar keeps its place on whole pixels.
  static const double _lens = 30;

  late final SearchNoticeController _notice = AppScope.of(context).notice;

  /// What a screen reader need not say, because it was so all along.
  late final ReminderStatus _known;

  /// For the lens: how many images the phone opens a second, smoothed.
  final Stopwatch _clock = Stopwatch()..start();
  int _lastDone = -1;
  Duration _lastAt = Duration.zero;
  double _rate = 0;

  /// The lens's turns a second: as fast as images are really opened, and
  /// none while the search rests. While the list is read none is opened, and it
  /// turns slowly.
  double _lensSpeed(int done, ScanRest? rest) {
    final now = _clock.elapsed;
    if (_lastDone >= 0 && done > _lastDone) {
      final seconds = (now - _lastAt).inMicroseconds / 1e6;
      if (seconds > 0) {
        final rate = (done - _lastDone) / seconds;
        _rate = _rate == 0 ? rate : _rate * 0.7 + rate * 0.3;
      }
    }
    if (done != _lastDone) {
      _lastDone = done;
      _lastAt = now;
    }
    if (rest != null) return 0;
    return (0.25 + _rate / 200).clamp(0.25, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _known = _notice.state;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _notice,
    builder: (context, _) => _searching(context, widget.scan),
  );

  Widget _searching(BuildContext context, ScanController scan) {
    final text = AppText.of(context);
    final total = scan.progress?.total ?? 0;
    final done = scan.progress?.done ?? 0;
    final rest = scan.progress?.rest;
    final counting = scan.isCounting;
    final notice = _notice.state;
    final still = scan.goesOnBehind ? text.scanBehind : text.scanStill;
    // The numbers have room of their own, empty until they are known, and
    // enough for the longest. Otherwise the shelves would move with them.
    final most = text.number(total > 88888 ? 888888 : 88888);
    // The lens stands beside the bar and its line.
    final progress = Row(
      spacing: KitSpace.s,
      children: <Widget>[
        KitLens(
          key: widget.lens,
          size: _lens,
          speed: _lensSpeed(done, rest),
          fed: counting ? total : done,
        ),
        Expanded(
          child: KitProgress.quiet(
            labelRoom: <String>[
              text.scanProgress(most, most),
              text.scanListed(88888, most),
            ],
            label: total == 0
                ? ''
                : counting
                ? text.scanListed(total, text.number(total))
                : text.scanProgress(text.number(done), text.number(total)),
            value: total == 0
                ? null
                : counting
                ? 0
                : done / total,
          ),
        ),
      ],
    );
    final stop = KitButton(
      label: text.scanStop,
      kind: KitButtonKind.quiet,
      wide: false,
      low: _notice.exist,
      busy: scan.isStopping,
      onPressed: scan.stop,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Said once by a screen reader when the search begins to rest, and
        // after a tap on the button below. Nothing is said when it goes on.
        Semantics(
          container: true,
          liveRegion:
              rest != null || notice != ReminderStatus.off && notice != _known,
          child: KitRoom(
            switch (rest) {
              null => noticeLine(text, notice) ?? still,
              ScanRest.phoneIsHot => text.scanPhoneWarm,
              ScanRest.batteryIsLow => text.scanBatteryLow,
            },
            room: <String>[
              still,
              text.scanPhoneWarm,
              text.scanBatteryLow,
              if (_notice.exist) ...<String>[text.noticeOn, text.noticeBlocked],
            ],
            style: KitType.small.copyWith(
              color: KitColors.of(context).textMuted,
            ),
          ),
        ),
        // Large words need the whole width.
        if (KitType.isLarge(context)) ...<Widget>[
          progress,
          for (final button in <Widget>[
            if (_notice.exist) const TellMe(),
            stop,
          ])
            Align(alignment: AlignmentDirectional.centerStart, child: button),
        ] else if (_notice.exist) ...<Widget>[
          progress,
          Row(
            children: <Widget>[
              const Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TellMe(),
                ),
              ),
              stop,
            ],
          ),
        ] else
          Row(
            spacing: KitSpace.m,
            children: <Widget>[
              Expanded(child: progress),
              stop,
            ],
          ),
      ],
    );
  }
}

/// The person's own pictures pass into the lens until the first shelf is there.
/// Only when that takes a moment: mostly the shelves of the last visit come at
/// once.
class _Working extends StatefulWidget {
  const _Working(this.lens);

  final GlobalKey lens;

  @override
  State<_Working> createState() => _WorkingState();
}

class _WorkingState extends State<_Working> {
  bool _isDue = false;
  late final Timer _until = Timer(
    const Duration(milliseconds: 700),
    () => setState(() => _isDue = true),
  );

  @override
  void initState() {
    super.initState();
    _until;
  }

  @override
  void dispose() {
    _until.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !_isDue
      ? const SizedBox.shrink()
      : Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            const KitPictureRow(<Widget>[], showPlaces: true),
            Positioned.fill(child: PassingPictures(lens: widget.lens)),
          ],
        );
}

/// How many images and how much space, as measured on this phone.
class _Picked extends StatelessWidget {
  const _Picked(this.scan, {required this.large});

  final ScanController scan;

  /// Not beside the first images to clear, which matter more.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final count = scan.pickedCount;
    final picked = text.scanPicked(count, text.size(scan.pickedBytes));
    if (!large) {
      return Text('${text.number(count)} $picked', style: KitType.label);
    }
    return _Large(count, picked);
  }
}

/// The way to what is ticked on all shelves together (B77). It says "move" only
/// to whoever has Pro, because everybody else moves a part of them there.
class _Everything extends StatefulWidget {
  const _Everything({
    required this.count,
    required this.besideFirst,
    required this.onOpen,
  });

  final int count;

  /// The first images to clear stand above, with a button of their own. One
  /// main button is enough then, unless the person has Pro.
  final bool besideFirst;
  final VoidCallback onOpen;

  @override
  State<_Everything> createState() => _EverythingState();
}

class _EverythingState extends State<_Everything> {
  late final Stream<ProStatus> _pro = AppScope.of(context).store.status();

  @override
  Widget build(BuildContext context) => StreamBuilder<ProStatus>(
    stream: _pro,
    builder: (context, pro) {
      final hasPro = pro.data == ProStatus.pro;
      if (!hasPro && widget.besideFirst) return const SizedBox.shrink();
      final text = AppText.of(context);
      return KitButton(
        label: (hasPro ? text.allMove : text.allSee)(text.number(widget.count)),
        kind: hasPro && !widget.besideFirst
            ? KitButtonKind.primary
            : KitButtonKind.secondary,
        onPressed: widget.onOpen,
      );
    },
  );
}

/// One number that matters most, and what it counts.
class _Large extends StatelessWidget {
  const _Large(this.count, this.words);

  final int count;
  final String words;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          AppText.of(context).number(count),
          style: KitType.number.copyWith(color: KitColors.of(context).primary),
        ),
        Text(words, style: KitType.label),
      ],
    ),
  );
}

class _OnlySomeNote extends StatelessWidget {
  const _OnlySomeNote({required this.explain, required this.onAllowAll});

  final bool explain;
  final VoidCallback onAllowAll;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final allow = KitButton(
      label: text.permissionAllowAll,
      kind: KitButtonKind.secondary,
      onPressed: onAllowAll,
    );
    if (!explain) {
      return Padding(
        padding: const EdgeInsets.only(top: KitSpace.m),
        child: allow,
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: KitSpace.m),
      padding: const EdgeInsets.all(KitSpace.m),
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: KitShape.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: KitSpace.s,
        children: <Widget>[
          Text(
            text.scanSelectedNote,
            style: KitType.body.copyWith(color: colors.onPrimarySoft),
          ),
          allow,
        ],
      ),
    );
  }
}
