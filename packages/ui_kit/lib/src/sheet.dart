import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'heading.dart';
import 'measures.dart';
import 'type.dart';

/// Opens a [KitSheet] from the lower edge. It scrolls when the text is large.
Future<T?> showKitSheet<T>(
  BuildContext context, {
  required String title,
  String? message,
  Widget? child,
  List<Widget> Function(BuildContext context)? actions,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  // The space above the sheet closes it. Its usual name is "Scrim".
  barrierLabel: MaterialLocalizations.of(context).closeButtonTooltip,
  useSafeArea: true,
  builder: (context) => KitSheet(
    title: title,
    message: message,
    actions: actions?.call(context) ?? const [],
    child: child,
  ),
);

/// A title, a message, anything else, then the buttons one under another.
class KitSheet extends StatelessWidget {
  const KitSheet({
    super.key,
    required this.title,
    this.message,
    this.child,
    this.actions = const [],
  });

  final String title;
  final String? message;
  final Widget? child;

  /// The main step first.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final message = this.message;
    final child = this.child;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          KitSpace.screen,
          KitSpace.l,
          KitSpace.screen,
          KitSpace.m,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitHeading(
              child: Text(
                title,
                style: KitType.heading.copyWith(color: c.text),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: KitSpace.s),
              Text(message, style: KitType.body.copyWith(color: c.textMuted)),
            ],
            if (child != null) ...[const SizedBox(height: KitSpace.m), child],
            if (actions.isNotEmpty) const SizedBox(height: KitSpace.l),
            for (final (i, action) in actions.indexed) ...[
              if (i > 0) const SizedBox(height: KitSpace.s),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
