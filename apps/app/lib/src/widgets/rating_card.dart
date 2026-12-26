import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../state/rating_question.dart';
import '../words.dart';

/// The one question for a rating, on Android. Google asks apps not to ask first
/// whether people like the app, nor for a certain number of stars.
class RatingCard extends StatefulWidget {
  const RatingCard({required this.question, super.key});

  final RatingQuestion question;

  @override
  State<RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends State<RatingCard> {
  bool _answered = false;

  Future<void> _rate() async {
    final messages = ScaffoldMessenger.of(context);
    final text = AppText.of(context);
    if (!await PhoneShop.openPage()) {
      KitTouch.failed();
      messages.showSnackBar(SnackBar(content: Text(text.remindersFailed)));
      return;
    }
    await widget.question.rated();
    if (mounted) setState(() => _answered = true);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    // Keeps its room after the answer, so that no button moves.
    return Visibility(
      visible: !_answered,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Container(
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
            Text(text.ratingAsk(text.appName), style: KitType.body),
            Wrap(
              spacing: KitSpace.s,
              children: <Widget>[
                KitButton(
                  label: text.ratingYes,
                  kind: KitButtonKind.quiet,
                  wide: false,
                  onPressed: () => unawaited(_rate()),
                ),
                KitButton(
                  label: text.ratingNo,
                  kind: KitButtonKind.quiet,
                  wide: false,
                  onPressed: () => setState(() => _answered = true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
