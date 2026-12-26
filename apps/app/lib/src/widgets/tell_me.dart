import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';

/// What stands above [TellMe] once it was tapped. Null: nothing new to say.
String? noticeLine(AppText text, ReminderStatus state) => switch (state) {
  ReminderStatus.off => null,
  ReminderStatus.on => text.noticeOn,
  ReminderStatus.blocked => text.noticeBlocked,
};

/// "Tell me when it's done", and after a tap the way to take it back, or to the
/// phone's settings when the phone shows no notices. The line above it, see
/// [noticeLine], says what is true now.
class TellMe extends StatelessWidget {
  const TellMe({super.key});

  Future<void> _choose(BuildContext context, {required bool on}) async {
    final messages = ScaffoldMessenger.of(context);
    final text = AppText.of(context);
    if (await AppScope.of(context).notice.choose(on: on)) return;
    KitTouch.failed();
    messages.showSnackBar(SnackBar(content: Text(text.remindersFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.notice,
      builder: (context, _) {
        final (label, icon, onPressed) = switch (app.notice.state) {
          ReminderStatus.off => (
            text.noticeOffer,
            Icons.notifications_none_rounded,
            () => unawaited(_choose(context, on: true)),
          ),
          ReminderStatus.on => (
            text.noticeTakeBack,
            Icons.notifications_off_outlined,
            () => unawaited(_choose(context, on: false)),
          ),
          ReminderStatus.blocked => (
            text.noticeAllow,
            Icons.settings_outlined,
            () => unawaited(app.engine.openSystemSettings()),
          ),
        };
        return KitButton(
          label: label,
          icon: icon,
          kind: KitButtonKind.quiet,
          wide: false,
          low: true,
          room: <String>[
            text.noticeOffer,
            text.noticeTakeBack,
            text.noticeAllow,
          ],
          busy: app.notice.busy,
          onPressed: onPressed,
        );
      },
    );
  }
}
