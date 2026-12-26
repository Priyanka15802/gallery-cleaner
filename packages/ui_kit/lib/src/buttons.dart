import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';
import 'room.dart';
import 'type.dart';

enum KitButtonKind {
  /// The one main step of a screen.
  primary,

  /// Another step, equally allowed.
  secondary,

  /// A way out, such as "Not now".
  quiet,
}

/// A button whose words wrap instead of being cut off at large text sizes.
class KitButton extends StatelessWidget {
  const KitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = KitButtonKind.primary,
    this.icon,
    this.busy = false,
    this.wide = true,
    this.low = false,
    this.room = const [],
    this.spoken,
    this.live = false,
  });

  final String label;

  /// Null makes the button inactive.
  final VoidCallback? onPressed;
  final KitButtonKind kind;
  final IconData? icon;

  /// Shows a turning ring and ignores presses.
  final bool busy;

  /// Fills the width it is given.
  final bool wide;

  /// Only as tall as a finger needs, for a small step beside other things.
  final bool low;

  /// Other words that may come to stand here. The button is always tall enough
  /// for them.
  final List<String> room;

  /// What a screen reader says instead of [label], where the label alone does
  /// not tell what it is for. It begins with the label.
  final String? spoken;

  /// Reads the words out when they change.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final (Color? fill, Color ink, Color? edge) = switch (kind) {
      KitButtonKind.primary => (c.primary, c.onPrimary, null),
      KitButtonKind.secondary => (c.surface, c.primary, c.outline),
      KitButtonKind.quiet => (null, c.primary, null),
    };
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(
          wide ? double.infinity : KitSpace.touch,
          low ? KitSpace.touch : 56,
        ),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          // Without a fill or an edge, its words line up with the text around.
          horizontal: kind == KitButtonKind.quiet && !wide
              ? KitSpace.xs
              : KitSpace.l,
          vertical: low ? KitSpace.xs : KitSpace.s,
        ),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: KitShape.button),
      ),
      elevation: const WidgetStatePropertyAll(0),
      textStyle: WidgetStatePropertyAll(KitType.label),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => fill == null
            ? null
            : states.contains(WidgetState.disabled) && !busy
            ? c.surfaceMuted
            : fill,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) && !busy ? c.textMuted : ink,
      ),
      side: edge == null
          ? null
          : WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.disabled)
                    ? c.outlineSoft
                    : edge,
              ),
            ),
    );
    return TextButton(
      style: style,
      onPressed: busy ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy) ...[
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: ink),
            ),
            const SizedBox(width: KitSpace.s + KitSpace.xs),
          ] else if (icon != null) ...[
            Icon(icon, size: MediaQuery.textScalerOf(context).scale(22)),
            const SizedBox(width: KitSpace.s),
          ],
          Flexible(
            child: Semantics(
              liveRegion: live,
              label: spoken,
              excludeSemantics: spoken != null,
              child: KitRoom(
                label,
                room: room,
                // Beside its icon, also when it is shorter than its room.
                textAlign: icon != null && room.isNotEmpty
                    ? TextAlign.start
                    : TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
