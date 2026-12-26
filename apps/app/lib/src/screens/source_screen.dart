import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../widgets/steps.dart';

/// "Stop it at the source": two settings inside WhatsApp, for this phone.
///
/// The download comes first, because only that saves space. The setting for
/// one group just keeps its images out of the gallery.
class SourceScreen extends StatelessWidget {
  const SourceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final iPhone = defaultTargetPlatform == TargetPlatform.iOS;
    final parts = <Widget>[
      // Here and not in the bar, where large text would cut it off.
      KitHeading(
        ofScreen: true,
        child: Text(text.sourceTitle, style: KitType.title),
      ),
      Text(
        text.sourceIntro,
        style: KitType.body.copyWith(color: colors.textMuted),
      ),
      Steps(
        text.sourceAllTitle,
        message: text.sourceAll,
        iPhone
            ? <String>[
                text.sourceOpenIphone,
                text.sourceStorage,
                text.sourceNever,
              ]
            : <String>[
                text.sourceOpenAndroid,
                text.sourceStorage,
                text.sourceUntick,
                text.sourceRepeat,
              ],
      ),
      Steps(text.sourceGroupTitle, message: text.sourceGroup, <String>[
        text.sourceGroupOpen,
        text.sourceGroupName,
        iPhone ? text.sourceGroupIphone : text.sourceGroupAndroid,
      ]),
      Text(
        text.sourceNote,
        style: KitType.small.copyWith(color: colors.textMuted),
      ),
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
