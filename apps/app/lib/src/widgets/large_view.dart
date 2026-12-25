import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../state/review_controller.dart';
import '../words.dart';
import 'thumbnail.dart';

/// One image, large, with the reasons in words and its tick.
class LargeView extends StatelessWidget {
  const LargeView(this.finding, {required this.review, super.key});

  final Finding finding;
  final ReviewController review;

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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            KitSpace.screen,
            0,
            KitSpace.screen,
            KitSpace.l,
          ),
          children: KitPageWidth.each(<Widget>[
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45,
              ),
              child: Center(
                heightFactor: 1,
                child: AspectRatio(
                  // Some files do not say how large they are.
                  aspectRatio: item.width > 0 && item.height > 0
                      ? item.width / item.height
                      : 1,
                  child: Semantics(
                    image: true,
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
            Semantics(
              header: true,
              child: Text(text.whyHere, style: KitType.heading),
            ),
            for (final line in text.why(finding))
              Padding(
                padding: const EdgeInsets.only(top: KitSpace.s),
                child: Text(line, style: KitType.body),
              ),
          ], insideMargins: true),
        ),
      ),
      bottomNavigationBar: !review.canTick(finding)
          ? null
          : SafeArea(
              child: KitPageWidth(
                child: Padding(
                  padding: const EdgeInsets.all(KitSpace.m),
                  child: ListenableBuilder(
                    listenable: review.ticks,
                    builder: (context, _) => KitButton(
                      label: switch ((review.isTicked(item.id), item.isVideo)) {
                        (true, false) => text.reviewUntickOne,
                        (false, false) => text.reviewTickOne,
                        (true, true) => text.videosUntickOne,
                        (false, true) => text.videosTickOne,
                      },
                      kind: KitButtonKind.secondary,
                      onPressed: () => review.toggle(item.id),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
