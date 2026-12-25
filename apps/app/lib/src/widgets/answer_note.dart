import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// What the person's answer to the phone's question means, read aloud when it
/// appears. The photo and the video questions share it.
class AnswerNote extends StatelessWidget {
  const AnswerNote(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primarySoft,
          borderRadius: KitShape.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(KitSpace.m),
          child: Text(
            words,
            style: KitType.body.copyWith(color: colors.onPrimarySoft),
          ),
        ),
      ),
    );
  }
}
