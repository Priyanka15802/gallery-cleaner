import 'dart:async';
import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../state/places.dart';
import '../words.dart';

/// Where the space is: how many images came from each place, and how large they
/// are. What is in the bin has a line of its own, because it still takes up
/// space. Only to look at. Nothing here moves anything.
class SpaceScreen extends StatefulWidget {
  const SpaceScreen({super.key});

  @override
  State<SpaceScreen> createState() => _SpaceScreenState();
}

class _SpaceScreenState extends State<SpaceScreen> {
  late final EngineApi _engine = AppScope.of(context).engine;

  Map<MediaSource, Place> _places = const <MediaSource, Place>{};
  bool _failed = false;

  /// What this app moved to the bin, which is in none of [_places]. Null when
  /// there is nothing.
  BinState? _bin;
  int _binVideos = 0;

  /// Videos have a line, which stays empty until they are counted.
  bool _withVideos = false;
  Place? _videos;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    final log = AppScope.of(context).binLog;
    if (_failed) setState(() => _failed = false);
    var places = const <MediaSource, Place>{};
    var withVideos = false;
    try {
      places = await readPlaces(_engine) ?? places;
      withVideos = !_isIphone && await maySeeVideos(_engine);
    } on Exception {
      // The page can do without videos, but not without images.
    }
    BinState? bin;
    var binVideos = 0;
    try {
      bin = await _engine.binState();
      binVideos = await log.videosIn(bin);
    } on Exception {
      // The Bin screen says so.
    }
    if (!mounted) return;
    setState(() {
      _places = places;
      _failed = places.isEmpty;
      _withVideos = withVideos;
      _bin = bin != null && bin.count > 0 ? bin : null;
      _binVideos = binVideos;
    });
    if (_failed || !withVideos) return;
    Place? videos;
    try {
      videos = await readChatVideos(_engine);
    } on Exception {
      // Their line goes away.
    }
    if (!mounted) return;
    setState(() {
      _videos = videos;
      _withVideos = videos != null && videos.count > 0;
    });
  }

  /// An iPhone does not tell where most images came from, so the numbers from
  /// chats would be too small. There they are among the other images.
  static bool get _isIphone => defaultTargetPlatform == TargetPlatform.iOS;

  List<Widget> _rows(AppText text) {
    final left = Map.of(_places);
    // What is left at the end is on no line of its own.
    Place take(Set<MediaSource> sources) =>
        addUp(<Place>[for (final source in sources) ?left.remove(source)]);
    final chats = take(_isIphone ? const <MediaSource>{} : chatPlaces);
    final screenshots = take(const <MediaSource>{MediaSource.screenshot});
    final downloads = take(const <MediaSource>{MediaSource.download});
    final camera = take(const <MediaSource>{MediaSource.camera});
    final other = addUp(left.values);
    final videos = _withVideos ? _videos : null;
    final bin = _bin;
    final Place? inBin = bin == null
        ? null
        // As in [readPlaces]: an iPhone may not know the size.
        : (count: bin.count, bytes: bin.bytes == 0 ? null : bin.bytes);
    final all = <Place>[
      chats,
      ?videos,
      screenshots,
      downloads,
      camera,
      other,
      ?inBin,
    ];
    final most = all.fold(1, (most, place) => math.max(most, place.bytes ?? 0));
    // Beside a place of unknown size, the longest bar may not be the largest.
    final compares = addUp(all).bytes != null;

    double? share(int? bytes) =>
        bytes == null || !compares ? null : bytes / most;

    _PlaceRow row(
      IconData icon,
      String title,
      Place? place,
      String Function(int, String) count, {
      String? note,
    }) {
      final bytes = place?.bytes;
      return _PlaceRow(
        icon: icon,
        title: title,
        detail: place == null
            ? ''
            : <String>[
                count(place.count, text.number(place.count)),
                if (bytes != null) text.size(bytes),
              ].join(', '),
        share: share(bytes),
        note: note,
      );
    }

    return <Widget>[
      if (chats.count > 0)
        row(
          Icons.chat_bubble_outline_rounded,
          text.spaceChats,
          chats,
          text.spaceImages,
        ),
      if (_withVideos)
        row(
          Icons.play_circle_outline_rounded,
          text.spaceChatVideos,
          videos,
          text.spaceVideos,
        ),
      // Beside the chats, where most of it came from.
      if (bin != null && inBin != null)
        _PlaceRow(
          icon: Icons.delete_outline,
          title: text.binTitle,
          detail: inBin.bytes == null
              ? text.howBin
              : text.inBin(bin, _binVideos),
          share: share(inBin.bytes),
        ),
      if (screenshots.count > 0)
        row(
          Icons.smartphone_rounded,
          text.spaceScreenshots,
          screenshots,
          text.spaceImages,
        ),
      if (downloads.count > 0)
        row(
          Icons.download_rounded,
          text.spaceDownloads,
          downloads,
          text.spaceImages,
        ),
      if (camera.count > 0)
        row(
          Icons.photo_camera_outlined,
          text.spaceCamera,
          camera,
          text.spacePhotos,
          note: text.spaceCameraNote,
        ),
      if (other.count > 0)
        row(
          Icons.photo_library_outlined,
          text.spaceOther,
          other,
          text.spaceImages,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final parts = <Widget>[
      // Here and not in the bar, where large text would cut it off.
      KitHeading(
        ofScreen: true,
        child: Text(text.spaceTitle, style: KitType.title),
      ),
      if (_failed)
        CalmNote(
          icon: Icons.refresh_rounded,
          title: text.scanFailed,
          message: text.calmNothingChanged,
          action: KitButton(label: text.tryAgain, onPressed: _read),
        )
      else ...<Widget>[
        Text(
          text.spaceIntro,
          style: KitType.body.copyWith(color: KitColors.of(context).textMuted),
        ),
        ..._rows(text),
      ],
    ];
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            KitSpace.screen,
            KitSpace.s,
            KitSpace.screen,
            KitSpace.pageEnd(context),
          ),
          itemCount: parts.length,
          separatorBuilder: (_, _) => const SizedBox(height: KitSpace.l),
          itemBuilder: (_, i) =>
              KitPageWidth(insideMargins: true, child: parts[i]),
        ),
      ),
    );
  }
}

/// One place. It cannot be tapped and does not look as if it could.
class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.share,
    this.note,
  });

  final IconData icon;
  final String title;
  final String detail;

  /// Its size beside the largest place's, from 0 to 1. Null when not known.
  final double? share;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    final share = this.share;
    final note = this.note;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: KitSpace.m,
        children: <Widget>[
          LineIcon(icon, beside: KitType.label, color: colors.primary),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: KitType.label),
                Text(detail, style: KitType.body),
                if (note != null)
                  Text(
                    note,
                    style: KitType.small.copyWith(color: colors.textMuted),
                  ),
                if (share != null)
                  // The words above say it all.
                  ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(top: KitSpace.s),
                      child: FractionallySizedBox(
                        widthFactor: share.clamp(0.02, 1),
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: KitShape.picture,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
