import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/rating_question.dart';
import '../state/kept_photo.dart';
import '../widgets/bin_panel.dart';
import '../widgets/gallery_drawing.dart';
import '../widgets/kept_photo_card.dart';
import '../widgets/rating_card.dart';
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

  /// How long Done stands before the iPhone asks, as Apple's guide does it.
  static const Duration _moment = Duration(seconds: 2);

  bool _showPro = false;
  bool _showRating = false;

  /// One of the person's own photos. Never beside the card about Pro or the
  /// question for a rating.
  KeptPhoto? _kept;
  Timer? _beforeAsking;

  late final RatingQuestion _rating;

  /// The search still ran when this screen opened.
  late final bool _searchGoesOn = AppScope.of(context).scan.isRunning;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _rating = RatingQuestion(scope.notes, scope.now);
    unawaited(_fill());
  }

  @override
  void dispose() {
    _beforeAsking?.cancel();
    super.dispose();
  }

  /// At most one of the three: Pro, then a rating, then one of the person's own
  /// photos.
  Future<void> _fill() async {
    final AppScope(:scan, :keptPhoto) = AppScope.of(context);
    final pro = await _checkPro();
    // Counted also when the person has already left.
    if (mounted && pro) setState(() => _showPro = true);
    final BinResult(:changedIds, :failedIds) = widget.result;
    if (changedIds.isEmpty) return;
    final due = await _rating.cleaned(
      allWell:
          failedIds.isEmpty && scan.progress?.stage != ScanStage.failed && !pro,
    );
    if (!mounted || pro) return;
    if (!due) {
      final photo = keptPhoto.take(moved: changedIds);
      if (photo != null) setState(() => _kept = photo);
      return;
    }
    if (PhoneShop.asksItself) {
      _beforeAsking = Timer(_moment, () => unawaited(_letPhoneAsk()));
    } else if (await _rating.asking() && mounted) {
      setState(() => _showRating = true);
    }
  }

  Future<void> _letPhoneAsk() async {
    // Not on top of the share card, Pro or anything else opened meanwhile.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (await _rating.asking()) await PhoneShop.ask();
  }

  /// The Pro card appears once, after the first free clean, and never again.
  Future<bool> _checkPro() async {
    final scope = AppScope.of(context);
    try {
      if (await scope.notes.read(_proShown) != null) return false;
      if (await scope.store.status().first != ProStatus.free) return false;
      await scope.notes.write(_proShown, 'yes');
      return true;
    } on Exception {
      return false;
    }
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
            if (_showRating) RatingCard(question: _rating),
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
