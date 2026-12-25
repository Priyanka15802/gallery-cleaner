import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// What to do in another app, one step per line.
class Steps extends StatelessWidget {
  const Steps(this.title, this.steps, {this.message, super.key});

  final String title;

  /// What the steps lead to, where the title does not say it all.
  final String? message;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    // Each line is a stop of its own, or all of it would be one long heading.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: KitSpace.xs,
        children: <Widget>[
          KitHeading(child: Text(title, style: KitType.label)),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: KitSpace.xs),
              child: Text(
                message,
                style: KitType.body.copyWith(
                  color: KitColors.of(context).textMuted,
                ),
              ),
            ),
          for (final (i, step) in steps.indexed)
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: KitSpace.s,
                children: <Widget>[
                  Text('${i + 1}.', style: KitType.body),
                  Expanded(child: Text(step, style: KitType.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
