import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/app_settings.dart';
import '../widgets/gallery_drawing.dart';
import '../widgets/page_body.dart';
import '../words.dart';

/// One line and one button.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({this.erased = false, super.key});

  /// The person has just erased this app's data.
  final bool erased;

  Future<void> _start(BuildContext context) async {
    debugPrint('B71 ${DateTime.now()} start pressed');
    final access = await AppScope.of(context).engine.access();
    debugPrint('B71 ${DateTime.now()} access is $access, ${context.mounted}');
    if (!context.mounted) return;
    final canRead =
        access == PhotoAccess.full || access == PhotoAccess.selectedOnly;
    unawaited(
      Navigator.of(context)
          .pushReplacementNamed(canRead ? Routes.shelves : Routes.permission),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    // Large text needs the room more than a drawing does.
    final drawing = KitType.isLarge(context) ? null : const GalleryDrawing();
    // On a phone on its side the drawing would push the words off the screen.
    final sideways = KitSpace.isSideways(context);
    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          // Very large letters shrink a little rather than leave the screen.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: <Widget>[
                  for (final MapEntry(key: code, value: name)
                      in languages.entries)
                    if (code != text.localeName)
                      // Said in its own language, or it could not be
                      // understood.
                      Semantics(
                        localeForSubtree: Locale(code),
                        container: true,
                        child: TextButton(
                          onPressed: () =>
                              AppScope.of(context).settings.locale = Locale(
                                code,
                              ),
                          child: Text(name),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(width: KitSpace.s),
        ],
      ),
      body: PageBody(
        beside: sideways ? drawing : null,
        actions: <Widget>[
          KitButton(
            label: text.welcomeButton,
            onPressed: () => _start(context),
          ),
        ],
        children: <Widget>[
          // Not beside the button, which stays in sight only when it is alone.
          if (erased)
            Semantics(
              liveRegion: true,
              child: Text(
                text.eraseDone,
                style: KitType.body.copyWith(color: colors.textMuted),
              ),
            ),
          if (!sideways && drawing != null) ...<Widget>[
            drawing,
            const SizedBox(height: KitSpace.xs),
          ],
          Text(
            text.appName,
            style: KitType.label.copyWith(color: colors.primary),
          ),
          KitHeading(
            ofScreen: true,
            child: Text(
              // The gallery of someone who comes back need not be full.
              AppScope.of(context).scan.wasHere
                  ? text.welcomeBack
                  : text.welcomeLine,
              style: KitType.title,
            ),
          ),
        ],
      ),
    );
  }
}
