import 'package:material_ui/material_ui.dart';

import 'arrive.dart';
import 'colors.dart';
import 'measures.dart';
import 'type.dart';

/// Fills a screen, or a part of one, that has nothing else to show: nothing
/// was found, or something did not work. Says it in one line, then what
/// happens next. An error looks the same, because nothing was lost.
class CalmNote extends StatelessWidget {
  const CalmNote({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  /// Decoration only. The words carry the meaning.
  final IconData icon;
  final String title;
  final String? message;

  /// Usually one [KitButton].
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final message = this.message;
    final action = this.action;
    return KitArrive(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: KitSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 88,
                    child: Icon(icon, size: 40, color: c.onPrimarySoft),
                  ),
                ),
              ),
            ),
            const SizedBox(height: KitSpace.m),
            // Read aloud when it appears.
            Semantics(
              container: true,
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: KitType.heading.copyWith(color: c.text),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: KitSpace.s),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: KitType.body.copyWith(color: c.textMuted),
                    ),
                  ],
                ],
              ),
            ),
            if (action != null) ...[const SizedBox(height: KitSpace.l), action],
          ],
        ),
      ),
    );
  }
}
