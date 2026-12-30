import 'dart:async';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/one_move.dart';
import '../state/rating_question.dart';
import '../state/kept_photo.dart';
import '../widgets/bin_panel.dart';
import '../widgets/gallery_drawing.dart';
import '../widgets/kept_photo_card.dart';
import '../widgets/lens_flight.dart';
import '../widgets/rating_card.dart';
import '../widgets/share_card.dart';
import '../widgets/thumbnail.dart';
import '../words.dart';

/// What [Routes.done] takes when there is more to say than the [BinResult].
final class Moved {
  const Moved(this.result, {this.videos = false, this.more = false});

  final BinResult result;

  /// What was moved are videos.
  final bool videos;

  /// Others are still ticked on the shelf below, which waits for the person.
  final bool more;
}

class DoneScreen extends StatefulWidget {
  const DoneScreen({
    required this.result,
    this.videos = false,
    this.more = false,
    super.key,
  });

  final BinResult result;

  /// What was moved are videos.
  final bool videos;

  /// The way back leads to those that are still ticked.
  final bool more;

  @override
  State<DoneScreen> createState() => _DoneScreenState();
}

class _DoneScreenState extends State<DoneScreen> {
  static const String _proShown = 'pro_card_shown';

  /// How long Done stands before the iPhone asks, as Apple's guide does it.
  static const Duration _moment = Duration(seconds: 2);

  bool _showPro = false;
  bool _showRating = false;

  /// It is known whether one of the cards shows. "Share a card" stands back
  /// for them, and comes only then, so that it never goes away again.
  bool _isFilled = false;

  /// One of the person's own photos. Never beside the card about Pro or the
  /// question for a rating.
  KeptPhoto? _kept;
  Timer? _beforeAsking;

  late final RatingQuestion _rating;

  /// The moved images, flying from their shelf into the lens (C42). While
  /// they fly, the lens stands where the picture of Done will be.
  List<(String, Rect)>? _flying = LensFlight.take();
  final GlobalKey _picturePlace = GlobalKey();
  Rect? _lens;

  @override
  void initState() {
    super.initState();
    if (_flying != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _placeLens());
    }
    final scope = AppScope.of(context);
    _rating = RatingQuestion(scope.notes, scope.now);
    unawaited(
      _fill().whenComplete(() {
        if (mounted) setState(() => _isFilled = true);
      }),
    );
  }

  @override
  void dispose() {
    _beforeAsking?.cancel();
    super.dispose();
  }

  void _placeLens() {
    final box = _picturePlace.currentContext?.findRenderObject();
    if (!mounted) return;
    if (box is! RenderBox || !box.hasSize) {
      setState(() => _flying = null);
      return;
    }
    final at = box.localToGlobal(Offset.zero) & box.size;
    // A little larger than the picture is tall, in its middle.
    final side = at.height * 1.4;
    setState(
      () =>
          _lens = Rect.fromCenter(center: at.center, width: side, height: side),
    );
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
    // A clean that goes on is counted once, at its end.
    final due =
        !widget.more &&
        await _rating.cleaned(
          allWell:
              failedIds.isEmpty &&
              scan.progress?.stage != ScanStage.failed &&
              !pro,
        );
    if (!mounted || pro) return;
    if (!due) {
      final photo = keptPhoto.take();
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

  /// The Pro card appears once, after the first clean, and never again.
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
    final flying = _flying;
    final lens = _lens;
    final panel = BinPanel(
      drawing: moved > 0 && kept == null
          ? flying == null
                ? const PhotosStayDrawing()
                // The picture plays once the images are in the lens.
                : SizedBox.fromSize(
                    key: _picturePlace,
                    size: PhotosStayDrawing.size,
                  )
          : null,
      gift: kept == null ? null : KeptPhotoCard(kept),
      heading: text.doneTitle,
      failedCount: widget.result.failedIds.length,
      failedAreVideos: widget.videos,
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: KitSpace.m,
        children: <Widget>[
          // The card speaks of images only.
          if (_isFilled &&
              !_showPro &&
              !_showRating &&
              moved > 0 &&
              !widget.videos)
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
        label: widget.more ? text.doneMore : text.backToShelves,
        kind: KitButtonKind.quiet,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
    return Scaffold(
      appBar: AppBar(),
      body: flying == null
          ? panel
          // Behind the words, so that the images never cover one.
          : Stack(
              children: <Widget>[
                if (lens != null)
                  Positioned.fill(
                    child: KitLensFlight(
                      lens: lens,
                      pictures: <(Rect, Widget)>[
                        for (final (id, at) in flying) (at, _picture(id)),
                      ],
                      onEnd: () {
                        if (mounted) setState(() => _flying = null);
                      },
                    ),
                  ),
                panel,
              ],
            ),
    );
  }
}

/// The image as it was on its shelf, from the first frame where it can be.
Widget _picture(String id) => switch (Thumbnail.remembered(id)) {
  final Uint8List bytes => Image.memory(
    bytes,
    fit: BoxFit.cover,
    gaplessPlayback: true,
    excludeFromSemantics: true,
  ),
  null => Thumbnail(id),
};

class _ProCard extends StatelessWidget {
  const _ProCard();

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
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
          KitHeading(
            child: Text(
              text.doneProTitle(text.number(OneMove.free)),
              style: KitType.label,
            ),
          ),
          Text(
            text.doneProAll,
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
