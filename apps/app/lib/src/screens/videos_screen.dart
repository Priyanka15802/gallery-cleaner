import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../widgets/answer_note.dart';
import '../widgets/page_body.dart';
import 'review_screen.dart';

/// The person's videos, a part of Pro.
///
/// Android 13 and later keep videos apart from photos, so this screen asks on
/// its own, and only once the person has opened it. It says why first, like
/// the question for photos, and every answer leads somewhere. Then the app
/// looks through the videos and shows them largest first.
class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

enum _Look { notYet, looking, done, failed }

class _VideosScreenState extends State<VideosScreen> {
  late final EngineApi _engine = AppScope.of(context).engine;

  /// The shelves offer Videos only for such an engine. Null for any other,
  /// and then this screen stays empty.
  late final VideoApi? _videos = switch (_engine) {
    final VideoApi videos => videos,
    _ => null,
  };
  late final AppLifecycleListener _lifecycle;

  /// Null until the phone has answered.
  PhotoAccess? _access;
  bool _asking = false;

  /// The person chose to go on with only the videos they shared.
  bool _someAreEnough = false;

  _Look _look = _Look.notYet;
  StreamSubscription<ScanProgress>? _running;

  /// A new one after each look, so that the list is read again.
  int _round = 0;

  bool get _canLook =>
      _access == PhotoAccess.full ||
      _access == PhotoAccess.selectedOnly && _someAreEnough;

  @override
  void initState() {
    super.initState();
    // The person may come back from the phone's settings with a new answer.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_asking) unawaited(_check());
      },
    );
    unawaited(_check());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    // Not cancelScan: it would also stop a search for forwards that is
    // still at work behind this screen.
    unawaited(_running?.cancel());
    super.dispose();
  }

  /// Reads the answer the phone already has. This never asks.
  Future<void> _check() async {
    final access = await _videos?.videoAccess();
    if (access == null) return;
    if (!_asking) _take(access);
  }

  Future<void> _ask() async {
    setState(() => _asking = true);
    try {
      _take(await _videos!.requestVideoAccess());
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  void _take(PhotoAccess access) {
    if (!mounted) return;
    final before = _access;
    setState(() => _access = access);
    if (!_canLook) return;
    // More videos to see after a change in the phone's settings.
    final more =
        before == PhotoAccess.selectedOnly && access == PhotoAccess.full;
    if (_look == _Look.notYet || more) _lookThrough();
  }

  void _useSome() {
    setState(() => _someAreEnough = true);
    _lookThrough();
  }

  void _lookThrough() {
    if (_look == _Look.looking) return;
    setState(() => _look = _Look.looking);
    void end(_Look look) {
      _running = null;
      if (!mounted) return;
      if (look == _Look.failed) KitTouch.failed();
      setState(() {
        _look = look;
        _round++;
      });
    }

    _running = _videos!.scanVideos().listen(
      (progress) {
        if (!progress.isFinished) return;
        end(progress.stage == ScanStage.failed ? _Look.failed : _Look.done);
      },
      onError: (Object _) => end(_Look.failed),
      onDone: () {
        if (_look == _Look.looking) end(_Look.done);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final access = _access;
    if (access == null) return Scaffold(appBar: AppBar());
    if (!_canLook) return _question(text, access);
    return switch (_look) {
      _Look.done => ReviewScreen.videos(key: ValueKey<int>(_round)),
      _Look.failed => Scaffold(
        appBar: AppBar(title: Text(text.videosTitle)),
        body: PageBody(
          children: <Widget>[
            CalmNote(
              icon: Icons.refresh_rounded,
              title: text.videosFailed,
              message: text.calmNothingChanged,
              action: KitButton(label: text.tryAgain, onPressed: _lookThrough),
            ),
          ],
        ),
      ),
      _Look.notYet || _Look.looking => Scaffold(
        appBar: AppBar(title: Text(text.videosTitle)),
        body: PageBody(
          children: <Widget>[KitProgress(label: text.videosLooking)],
        ),
      ),
    };
  }

  /// Why the app wants the videos, and what the phone's answer means.
  Widget _question(AppText text, PhotoAccess access) {
    final muted = KitType.body.copyWith(color: KitColors.of(context).textMuted);
    final some = access == PhotoAccess.selectedOnly;
    final answer = switch (access) {
      PhotoAccess.selectedOnly => text.videosSelected,
      PhotoAccess.denied => text.videosDenied,
      PhotoAccess.blocked => text.videosBlocked,
      PhotoAccess.notAsked || PhotoAccess.full => null,
    };
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        actions: switch (access) {
          PhotoAccess.notAsked || PhotoAccess.full => <Widget>[
            KitButton(
              label: text.permissionButton,
              onPressed: _ask,
              busy: _asking,
            ),
          ],
          PhotoAccess.denied => <Widget>[
            KitButton(
              label: text.permissionAskAgain,
              onPressed: _ask,
              busy: _asking,
            ),
          ],
          PhotoAccess.selectedOnly => <Widget>[
            KitButton(label: text.videosUseSelected, onPressed: _useSome),
            KitButton(
              label: text.videosAllowAll,
              kind: KitButtonKind.secondary,
              onPressed: _engine.openSystemSettings,
            ),
          ],
          PhotoAccess.blocked => <Widget>[
            KitButton(
              label: text.permissionOpenSettings,
              onPressed: _engine.openSystemSettings,
            ),
          ],
        },
        children: <Widget>[
          KitHeading(
            ofScreen: true,
            child: Text(
              some ? text.videosSelectedTitle : text.videosAskTitle,
              style: KitType.title,
            ),
          ),
          if (answer != null) KitArrive(child: AnswerNote(answer)),
          if (!some) ...<Widget>[
            Text(text.videosWhy, style: KitType.body),
            if (answer == null) Text(text.videosNext, style: KitType.label),
            if (defaultTargetPlatform == TargetPlatform.android)
              Text(text.permissionNoInternet, style: muted),
          ],
        ],
      ),
    );
  }
}
