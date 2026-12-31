import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';

/// Five short steps, in the order they happen.
class HowScreen extends StatelessWidget {
  const HowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final steps = <(IconData, String, String)>[
      (
        Icons.search,
        text.howLookTitle,
        <String>[
          text.howLook,
          if (AppScope.of(context).scan.goesOnBehind)
            text.howBehind
          else
            text.scanCharging,
          if (AppScope.of(context).notice.exist) text.howNotice,
        ].join(' '),
      ),
      (Icons.photo_library_outlined, text.howShelvesTitle, text.howShelves),
      (Icons.lock_outline, text.howSafeTitle, text.howSafe),
      (Icons.touch_app_outlined, text.howChooseTitle, text.howChoose),
      (
        Icons.delete_outline,
        text.howBinTitle,
        <String>[
          text.howBin,
          // On an iPhone they are in Photos, whether the app is there or not.
          if (defaultTargetPlatform == TargetPlatform.android) text.howBinHere,
        ].join(' '),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(text.howTitle)),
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
          itemCount: steps.length,
          separatorBuilder: (_, _) => const SizedBox(height: KitSpace.l),
          itemBuilder: (context, i) {
            final (icon, title, body) = steps[i];
            return KitPageWidth(
              insideMargins: true,
              // Two stops, or all of it would be one long heading.
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: KitSpace.xs,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: KitSpace.m,
                      children: <Widget>[
                        LineIcon(
                          icon,
                          beside: KitType.label,
                          color: colors.primary,
                        ),
                        Expanded(
                          child: KitHeading(
                            child: Text(title, style: KitType.label),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      body,
                      style: KitType.body.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
