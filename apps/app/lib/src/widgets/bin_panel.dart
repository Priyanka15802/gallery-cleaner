import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../words.dart';
import 'lens_flight.dart';
import 'steps.dart';
import 'thumbnail.dart';

/// What is in the bin and what can be done about it. Done and Bin share it,
/// so the rule "nothing is freed before the bin is emptied" lives here once.
class BinPanel extends StatefulWidget {
  const BinPanel({
    this.drawing,
    this.heading,
    this.note,
    this.gift,
    this.failedCount = 0,
    this.offerRestore = false,
    this.failedAreVideos = false,
    this.extra,
    this.lastAction,
    super.key,
  });

  /// Above the heading, and only together with it.
  final Widget? drawing;
  final String? heading;

  /// Below what is in the bin, once that is known.
  final Widget? note;
  final Widget? gift;
  final int failedCount;

  /// The ones in [failedCount] are videos.
  final bool failedAreVideos;

  /// Shows the images and lets the person bring them back.
  final bool offerRestore;
  final Widget? extra;
  final Widget? lastAction;

  @override
  State<BinPanel> createState() => _BinPanelState();
}

class _BinPanelState extends State<BinPanel> {
  late final AppLifecycleListener _lifecycle;
  BinState? _bin;
  List<String> _ids = const <String>[];

  /// The phone never said whether it moved these.
  List<String> _unconfirmed = const <String>[];

  /// How many of those in the bin are videos.
  int _videos = 0;
  final Set<String> _picked = <String>{};
  bool _emptying = false;
  bool _restoring = false;
  bool _failed = false;

  /// What the phone confirmed as deleted for good. Null until then.
  int? _freedBytes;

  /// Has picked an image. From then on the button says how many are picked.
  bool _hasPicked = false;

  /// The images brought back, flying out of the lens and up into the gallery
  /// (C42), with where the lens stands. Null while nothing flies.
  List<(String, Rect)>? _flyingOut;
  Rect? _lensOut;

  bool get _busy => _emptying || _restoring;

  @override
  void initState() {
    super.initState();
    // On an iPhone the person empties the bin in Photos and then comes back.
    _lifecycle = AppLifecycleListener(onResume: _load);
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final scope = AppScope.of(context);
    try {
      final bin = await scope.engine.binState();
      if (bin.count == 0) await scope.binLog.binIsEmpty();
      await scope.binLog.dropOldest(
        bin.count,
        (id) async => await scope.engine.thumbnail(id, size: 64) != null,
      );
      final ids = await scope.binLog.ids();
      final unconfirmed = await scope.binLog.unconfirmed();
      final videos = await scope.binLog.videosIn(bin);
      if (!mounted) return;
      setState(() {
        _failed = false;
        _bin = bin;
        _ids = ids;
        _unconfirmed = unconfirmed;
        _videos = videos;
        _picked.retainAll(<String>{...ids, ...unconfirmed});
      });
    } on Exception {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _empty() async {
    if (_busy) return;
    final scope = AppScope.of(context);
    setState(() => _emptying = true);
    try {
      final result = await scope.engine.emptyBin();
      await scope.binLog.deleted(result.changedIds);
      if (result.changedIds.isNotEmpty) {
        _freedBytes = (_freedBytes ?? 0) + result.bytes;
        KitTouch.done();
      } else if (!result.cancelledByPerson) {
        _sayFailed();
      }
    } on Exception {
      _sayFailed();
    }
    // Whoever has left in the meantime needs nothing more from this page.
    if (mounted) await _finish();
  }

  Future<void> _restore(List<String> ids) async {
    if (_busy) return;
    final scope = AppScope.of(context);
    final text = AppText.of(context);
    setState(() => _restoring = true);
    try {
      final result = await scope.engine.restoreFromBin(ids);
      if (mounted) _flyOut(result.changedIds);
      await scope.binLog.restored(result.changedIds);
      final back = result.changedIds.length;
      // An unconfirmed one was perhaps never in the bin. That is no failure,
      // unless nothing came back at all.
      final maybe = _unconfirmed.toSet();
      final known = result.failedIds.where((id) => !maybe.contains(id)).length;
      final failed = back == 0 ? result.failedIds.length : known;
      if (!result.cancelledByPerson) {
        back > 0 ? KitTouch.done() : KitTouch.failed();
        _say(
          <String>[
            if (back > 0) text.binRestored(back, text.number(back)),
            if (failed > 0) text.binNotRestored(failed, text.number(failed)),
          ].join(' '),
        );
      }
    } on Exception {
      _sayFailed();
    }
    // The button's words change from the picked ones to all of them. A quick
    // second tap was not meant for those.
    await Future<void>.delayed(KitMotion.arrive);
    if (mounted) await _finish();
  }

  /// The images brought back leave the grid at once and fly out of a lens in
  /// its middle, unless the phone wants stillness.
  void _flyOut(List<String> back) {
    if (back.isEmpty || KitStill.of(context)) return;
    final places = LensFlight.placesOf(context, back);
    if (places.isEmpty) return;
    var all = places.first.$2;
    for (final (_, at) in places) {
      all = all.expandToInclude(at);
    }
    final side = math.min(96, all.shortestSide).toDouble();
    final gone = back.toSet();
    setState(() {
      _flyingOut = places;
      _lensOut = Rect.fromCenter(center: all.center, width: side, height: side);
      _ids = _ids.where((id) => !gone.contains(id)).toList();
      _unconfirmed = _unconfirmed.where((id) => !gone.contains(id)).toList();
      _picked.removeAll(gone);
    });
  }

  Future<void> _finish() async {
    await _load();
    if (mounted) setState(() => _emptying = _restoring = false);
  }

  void _sayFailed() {
    if (!mounted) return;
    KitTouch.failed();
    _say(AppText.of(context).binFailed);
  }

  void _say(String message) {
    if (!mounted || message.isEmpty) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggle(String id) => setState(() {
    _hasPicked = true;
    if (!_picked.remove(id)) _picked.add(id);
  });

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final bin = _bin;
    final full = bin != null && bin.count > 0;
    final all = <String>[..._ids, ..._unconfirmed];
    final canRestore =
        widget.offerRestore && full && bin.canRestoreInApp && all.isNotEmpty;
    // Images brought back or deleted in another app are still on our list.
    // Then the pictures could be wrong, so only the count is shown.
    final images = canRestore
        ? <List<String>>[_ids, all].firstWhere(
            (list) => list.length == bin.count,
            orElse: () => const <String>[],
          )
        : const <String>[];
    // As many digits as all have, each as wide as they come.
    final widest = int.parse('8' * '${images.length}'.length);
    final actions = <Widget>[
      if (canRestore)
        KitButton(
          label: _picked.isEmpty
              ? text.binRestoreAll
              : text.binRestoreSome(
                  _picked.length,
                  text.number(_picked.length),
                ),
          // With large text the images stand below. They stay where they are
          // when a tick changes these words.
          room: images.isEmpty
              ? const <String>[]
              : <String>[
                  text.binRestoreAll,
                  text.binRestoreSome(1, text.number(1)),
                  text.binRestoreSome(widest, text.number(widest)),
                ],
          live: _hasPicked,
          kind: KitButtonKind.secondary,
          busy: _restoring,
          onPressed: _emptying
              ? null
              : () => _restore(_picked.isEmpty ? all : _picked.toList()),
        ),
      if (full && bin.canEmptyInApp) ...<Widget>[
        // Before the button, because nobody can take this step back.
        Padding(
          padding: const EdgeInsets.only(top: KitSpace.s),
          child: Text(
            _videos > 0 ? text.binEmptyNoteVideos : text.binEmptyNote,
            textAlign: TextAlign.center,
            style: KitType.body,
          ),
        ),
        KitButton(
          label: text.binEmptyNow,
          busy: _emptying,
          onPressed: _restoring ? null : _empty,
        ),
      ],
      ?widget.lastAction,
    ];
    final flying = _flyingOut;
    final lens = _lensOut;
    final page = SafeArea(
      top: false,
      child: Column(
        children: <Widget>[
          Expanded(
            child: CustomScrollView(
              slivers: <Widget>[
                SliverPadding(
                  padding: const EdgeInsets.all(KitSpace.screen),
                  sliver: SliverToBoxAdapter(
                    child: KitPageWidth(
                      insideMargins: true,
                      child: _words(text, bin, canRestore: canRestore),
                    ),
                  ),
                ),
                // With large text the buttons scroll along, or they would
                // leave no room for anything else. They come before the images,
                // because there can be thousands of those.
                if (_buttonsScroll(context))
                  SliverToBoxAdapter(child: _Actions(actions)),
                if (images.isNotEmpty) ...<Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      KitSpace.screen,
                      0,
                      KitSpace.screen,
                      KitSpace.m,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: KitPageWidth(
                        insideMargins: true,
                        child: Text(
                          text.binHintPick,
                          style: KitType.body.copyWith(
                            color: KitColors.of(context).textMuted,
                          ),
                        ),
                      ),
                    ),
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
                      itemCount: images.length,
                      itemBuilder: (context, i) => ImageTile(
                        key: ValueKey<String>(images[i]),
                        image: Thumbnail(images[i]),
                        ticked: _picked.contains(images[i]),
                        semanticLabel: text.binImage(
                          text.number(i + 1),
                          text.number(images.length),
                        ),
                        onTap: _busy ? () {} : () => _toggle(images[i]),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!_buttonsScroll(context)) _Actions(actions),
        ],
      ),
    );
    if (flying == null || lens == null) return page;
    // Behind the words, so that the images never cover one.
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: KitLensFlight(
            out: true,
            lens: lens,
            pictures: <(Rect, Widget)>[
              for (final (id, at) in flying) (at, _picture(id)),
            ],
            onEnd: () {
              if (mounted) setState(() => _flyingOut = _lensOut = null);
            },
          ),
        ),
        page,
      ],
    );
  }

  /// The image as it was in the grid, from the first frame where it can be.
  static Widget _picture(String id) => switch (Thumbnail.remembered(id)) {
    final Uint8List bytes => Image.memory(
      bytes,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    ),
    null => Thumbnail(id),
  };

  static bool _buttonsScroll(BuildContext context) =>
      KitType.isLarge(context) || MediaQuery.sizeOf(context).height < 500;

  Widget _words(AppText text, BinState? bin, {required bool canRestore}) {
    final heading = widget.heading;
    final freed = _freedBytes;
    final full = bin != null && bin.count > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: KitSpace.m,
      children: <Widget>[
        if (heading != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: KitSpace.s,
            children: <Widget>[
              ?widget.drawing,
              KitHeading(
                ofScreen: true,
                child: Text(heading, style: KitType.title),
              ),
            ],
          ),
        if (_failed && bin == null)
          CalmNote(
            icon: Icons.refresh_rounded,
            title: text.binUnknown,
            action: KitButton(label: text.tryAgain, onPressed: _load),
          )
        else if (_failed) ...<Widget>[
          Semantics(
            liveRegion: true,
            child: Text(text.binUnknown, style: KitType.body),
          ),
          KitButton(label: text.tryAgain, onPressed: _load),
        ],
        if (bin != null && !full && freed == null)
          CalmNote(icon: Icons.photo_library_outlined, title: text.binNothing)
        else if (bin != null)
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: KitSpace.s,
              children: <Widget>[
                if (freed != null)
                  Text(
                    full
                        ? text.binPartlyFreed(text.size(freed))
                        : text.binFreed(text.size(freed)),
                    style: KitType.body,
                  ),
                if (full) Text(text.inBin(bin, _videos), style: KitType.body),
                // Most galleries have a bin of their own, which may not show
                // what an app moved (docs/input/indian_phones.md, problem 2).
                if (canRestore) Text(text.binOnlyHere, style: KitType.body),
                // Said before anyone empties the bin: these can be images that
                // the person believes are still in the gallery.
                if (full && _unconfirmed.isNotEmpty && bin.count > _ids.length)
                  Text(text.binUnconfirmed, style: KitType.body),
              ],
            ),
          ),
        if (widget.failedCount > 0)
          Text(
            (widget.failedAreVideos ? text.videosNotMoved : text.someFailed)(
              widget.failedCount,
              text.number(widget.failedCount),
            ),
            style: KitType.body,
          ),
        if (bin != null) ?widget.note,
        if (bin != null) ?widget.gift,
        if (full && !bin.canEmptyInApp)
          Steps(text.binStepsEmptyTitle, <String>[
            text.binStepOpen,
            text.binStepFind,
            text.binStepSelect,
            text.binStepDelete,
          ]),
        if (full && !bin.canRestoreInApp)
          Steps(text.binStepsRestoreTitle, <String>[
            text.binStepOpen,
            text.binStepFind,
            text.binStepSelect,
            text.binStepRecover,
          ]),
        ?widget.extra,
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => children.isEmpty
      ? const SizedBox.shrink()
      : KitPageWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              KitSpace.screen,
              KitSpace.m,
              KitSpace.screen,
              KitSpace.m,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: KitSpace.s,
              children: children,
            ),
          ),
        );
}
