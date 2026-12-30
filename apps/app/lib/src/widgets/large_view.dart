import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../state/review_controller.dart';
import '../words.dart';
import 'thumbnail.dart';

/// One image, large, with the reasons in words and its tick.
class LargeView extends StatelessWidget {
  const LargeView(
    this.finding, {
    required this.review,
    required this.keep,
    super.key,
  });

  final Finding finding;
  final ReviewController review;

  /// True once the person wants to keep it. Whoever opened this view saves it.
  final ValueNotifier<bool> keep;

  /// On a small phone, or with large words, a large image would push the
  /// reasons below it out of sight.
  static double _roomForImage(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final isTight =
        !KitSpace.isSideways(context) &&
        (height < 700 || KitType.isLarge(context));
    return height * (isTight ? 0.33 : 0.45);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final item = finding.item;
    final about = '${text.spoken(item)}, ${text.size(item.bytes)}';
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        bottom: false,
        // Its own context, because the buttons below take the edge for themselves.
        child: Builder(
          builder: (context) => ListView(
            padding: EdgeInsets.fromLTRB(
              KitSpace.screen,
              0,
              KitSpace.screen,
              KitSpace.pageEnd(context),
            ),
            children: KitPageWidth.each(<Widget>[
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: _roomForImage(context)),
                child: Center(
                  heightFactor: 1,
                  child: AspectRatio(
                    // Some files do not say how large they are.
                    aspectRatio: item.width > 0 && item.height > 0
                        ? item.width / item.height
                        : 1,
                    child: Semantics(
                      image: true,
                      // What this screen is about, read out when it opens.
                      namesRoute: KitHeading.namesScreens ? true : null,
                      label: about,
                      child: ClipRRect(
                        borderRadius: KitShape.picture,
                        child: Thumbnail(
                          item.id,
                          size: 1024,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: KitSpace.s),
              ExcludeSemantics(
                child: Text(
                  about,
                  style: KitType.small.copyWith(color: colors.textMuted),
                ),
              ),
              const SizedBox(height: KitSpace.l),
              KitHeading(child: Text(text.whyHere, style: KitType.heading)),
              for (final line in text.why(
                finding,
                asScreenshot: review.isScreenshots,
                asPoster: review.isPosters,
                asAlike: review.isAlike,
                asBlurred: review.isBlurred,
                asNews: review.isNews,
              ))
                Padding(
                  padding: const EdgeInsets.only(top: KitSpace.s),
                  child: Text(line, style: KitType.body),
                ),
            ], insideMargins: true),
          ),
        ),
      ),
      bottomNavigationBar: !review.canTick(finding)
          ? null
          : KitBarText(
              child: SafeArea(
                child: KitPageWidth(
                  child: Padding(
                    padding: const EdgeInsets.all(KitSpace.m),
                    child: _Choice(finding, review: review, keep: keep),
                  ),
                ),
              ),
            ),
    );
  }
}

/// The tick, and below it a way to keep the image for good. Without that, a
/// shelf would tick it again the next time it opens.
class _Choice extends StatefulWidget {
  const _Choice(this.finding, {required this.review, required this.keep});

  final Finding finding;
  final ReviewController review;
  final ValueNotifier<bool> keep;

  @override
  State<_Choice> createState() => _ChoiceState();
}

class _ChoiceState extends State<_Choice> {
  /// Before the person chose to keep it.
  bool _wasTicked = false;
  bool _wasByHand = false;

  /// Has pressed something here. Before that, the button's words are not news.
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final _Choice(:finding, :review, :keep) = widget;
    final text = AppText.of(context);
    final id = finding.item.id;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[review.ticks, keep]),
      builder: (context, _) {
        final tick = KitButton(
          label: switch ((review.isTicked(id), finding.item.isVideo)) {
            (true, false) => text.reviewUntickOne,
            (false, false) => text.reviewTickOne,
            (true, true) => text.videosUntickOne,
            (false, true) => text.videosTickOne,
          },
          kind: KitButtonKind.secondary,
          live: _pressed,
          onPressed: () {
            _pressed = true;
            review.toggle(id);
          },
        );
        if (finding.guards.contains(Guard.keptByUser)) return tick;
        // Undo is not where Keep was, or a quick second tap would take the
        // choice back.
        final first = _same(keep.value, <Widget>[
          tick,
          KitButton(
            label: text.swipeUndo,
            kind: KitButtonKind.secondary,
            onPressed: () {
              if (_wasByHand) {
                review.setTicked(id, true);
              } else if (_wasTicked) {
                review.tickPick(id);
              }
              keep.value = false;
            },
          ),
        ]);
        final second = _same(keep.value, <Widget>[
          KitButton(
            label: text.reviewKeep,
            kind: KitButtonKind.quiet,
            onPressed: () {
              _pressed = true;
              _wasTicked = review.isTicked(id);
              _wasByHand = review.isByHand(id);
              review.setTicked(id, false);
              keep.value = true;
            },
          ),
          Semantics(
            liveRegion: keep.value,
            child: Text(
              text.guardKeptByUser,
              textAlign: TextAlign.center,
              style: KitType.label,
            ),
          ),
        ]);
        return KitSpace.isSideways(context)
            ? Row(
                spacing: KitSpace.m,
                children: <Widget>[
                  Expanded(child: first),
                  Expanded(child: second),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                spacing: KitSpace.xs,
                children: <Widget>[first, second],
              );
      },
    );
  }

  /// As large as the larger of the two, so that nothing moves after a tap.
  static Widget _same(bool kept, List<Widget> both) => IndexedStack(
    index: kept ? 1 : 0,
    alignment: Alignment.center,
    children: both,
  );
}
