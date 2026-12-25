import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';
import 'type.dart';

/// A bar with one line of text above it. Without a [value] it only shows that
/// work is going on.
class KitProgress extends StatelessWidget {
  const KitProgress({super.key, required this.label, this.value})
    : quiet = false;

  /// For work that goes on beside something more important.
  const KitProgress.quiet({super.key, required this.label, this.value})
    : quiet = true;

  final String label;

  /// From 0 to 1, or null when the end is not known yet.
  final double? value;

  /// A thin bar and a small, muted line.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final value = this.value?.clamp(0.0, 1.0);
    Widget bar(double? v) => LinearProgressIndicator(
      value: v,
      minHeight: quiet ? 4 : 10,
      color: c.primary,
      backgroundColor: c.surfaceMuted,
      borderRadius: KitShape.picture,
    );
    return Semantics(
      container: true,
      label: label,
      value: value == null ? null : '${(value * 100).round()}%',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: quiet
                ? KitType.small.copyWith(color: c.textMuted)
                : KitType.body.copyWith(color: c.text),
          ),
          const SizedBox(height: KitSpace.s),
          if (value == null)
            // Without movement, a half-full bar would look like a number.
            MediaQuery.disableAnimationsOf(context) ? bar(0) : bar(null)
          else
            TweenAnimationBuilder<double>(
              tween: Tween(end: value),
              duration: KitMotion.of(context, KitMotion.move),
              curve: KitMotion.curve,
              builder: (_, v, _) => bar(v),
            ),
        ],
      ),
    );
  }
}
