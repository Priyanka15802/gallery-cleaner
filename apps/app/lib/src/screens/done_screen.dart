import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/kept_photo.dart';
import '../widgets/bin_panel.dart';
import '../widgets/gallery_drawing.dart';
import '../widgets/kept_photo_card.dart';
import '../widgets/share_card.dart';
import '../widgets/tell_me.dart';
import '../words.dart';

/// What [Routes.done] takes after videos were moved, instead of the
/// [BinResult] alone.
final class MovedVideos {
  const MovedVideos(this.result);

  final BinResult result;
}

class DoneScreen extends StatefulWidget {
  const DoneScreen({required this.result, this.videos = false, super.key});

  final BinResult result;

  /// What was moved are videos.
  final bool videos;

  @override
  State<DoneScreen> createState() => _DoneScreenState();
}

class _DoneScreenState extends State<DoneScreen> {
  static const String _proShown = 'pro_card_shown';

  bool _showPro = false;

  /// One of the person's own photos. Never beside the card about Pro.
  KeptPhoto? _kept;

  /// The search still ran when this screen opened.
  late final bool _searchGoesOn = AppScope.of(context).scan.isRunning;

  @override
  void initState() {
    super.initState();
    unawaited(_fill());
  }

  Future<void> _fill() async {
    await _checkPro();
    if (!mounted || _showPro) return;
    final moved = widget.result.changedIds;
    if (moved.isEmpty) return;
    final photo = AppScope.of(context).keptPhoto.take(moved: moved);
    if (photo != null) setState(() => _kept = photo);
  }

  /// The Pro card appears once, after the first free clean, and never again.
  Future<void> _checkPro() async {
    final scope = AppScope.of(context);
    try {
      if (await scope.notes.read(_proShown) != null) return;
      if (await scope.store.status().first != ProStatus.free) return;
      await scope.notes.write(_proShown, 'yes');
    } on Exception {
      return;
    }
    if (mounted) setState(() => _showPro = true);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final moved = widget.result.changedIds.length;
    final kept = _kept;
    return Scaffold(
      appBar: AppBar(),
      body: BinPanel(
        drawing: moved > 0 && kept == null ? const PhotosStayDrawing() : null,
        gift: kept == null ? null : KeptPhotoCard(kept),
        heading: text.doneTitle,
        failedCount: widget.result.failedIds.length,
        failedAreVideos: widget.videos,
        extra: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: KitSpace.m,
          children: <Widget>[
            if (_searchGoesOn) const _GoesOn(),
            // The card speaks of images only.
            if (moved > 0 && !widget.videos)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: KitButton(
                  label: text.shareOffer,
                  icon: Icons.share_rounded,
                  kind: KitButtonKind.quiet,
                  wide: false,
                  onPressed: () => showShareCard(context, moved),
                ),
              ),
            if (_showPro) const _ProCard(),
          ],
        ),
        lastAction: KitButton(
          label: text.backToShelves,
          kind: KitButtonKind.quiet,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

/// The search that still runs behind this screen.
class _GoesOn extends StatefulWidget {
  const _GoesOn();

  @override
  State<_GoesOn> createState() => _GoesOnState();
}

class _GoesOnState extends State<_GoesOn> {
  /// What a screen reader need not say, because it was so all along.
  late final ReminderStatus _known;

  @override
  void initState() {
    super.initState();
    _known = AppScope.of(context).notice.state;
  }

  @override
  Widget build(BuildContext context) {
    final AppScope(:scan, :notice) = AppScope.of(context);
    final text = AppText.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[scan, notice]),
      // Keeps its room when the search ends, so that no button moves.
      builder: (context, _) => Visibility(
        visible: scan.isRunning,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              container: true,
              liveRegion:
                  notice.state != ReminderStatus.off && notice.state != _known,
              child: KitRoom(
                '${noticeLine(text, notice.state) ?? text.doneGoesOn} '
                '${text.scanCharging}',
                room: <String>[
                  if (notice.exist)
                    for (final line in <String>[
                      text.doneGoesOn,
                      text.noticeOn,
                      text.noticeBlocked,
                    ])
                      '$line ${text.scanCharging}',
                ],
                style: KitType.body.copyWith(
                  color: KitColors.of(context).textMuted,
                ),
              ),
            ),
            if (notice.exist) const TellMe(),
          ],
        ),
      ),
    );
  }
}

class _ProCard extends StatelessWidget {
  const _ProCard();

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final shelves = proShelves.map(text.shelf).join(', ');
    return Container(
      padding: const EdgeInsets.fromLTRB(
        KitSpace.m,
        KitSpace.m,
        KitSpace.m,
        KitSpace.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: KitShape.card,
        border: Border.all(color: colors.outlineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: KitSpace.xs,
        children: <Widget>[
          KitHeading(child: Text(text.doneProTitle, style: KitType.label)),
          Text(
            AppScope.of(context).engine is VideoApi
                ? text.doneProBodyVideos(shelves)
                : text.doneProBody(shelves),
            style: KitType.small.copyWith(color: colors.textMuted),
          ),
          KitButton(
            label: text.doneProButton,
            kind: KitButtonKind.quiet,
            wide: false,
            onPressed: () => Navigator.of(context).pushNamed(Routes.pro),
          ),
        ],
      ),
    );
  }
}
