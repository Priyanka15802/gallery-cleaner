import 'package:flutter/widgets.dart';

import 'measures.dart';

/// Keeps text and buttons no wider than [KitSpace.page]. On a phone held
/// upright it changes nothing.
class KitPageWidth extends StatelessWidget {
  const KitPageWidth({
    super.key,
    this.alignment = Alignment.topCenter,
    this.insideMargins = false,
    required this.child,
  });

  /// For the children of a list, which stays as wide as the screen so that it
  /// can be scrolled from anywhere.
  static List<Widget> each(
    List<Widget> children, {
    bool insideMargins = false,
  }) => <Widget>[
    for (final child in children)
      KitPageWidth(insideMargins: insideMargins, child: child),
  ];

  /// Where the child stands when there is more room than it needs.
  final AlignmentGeometry alignment;

  /// The side margins are already around it, not inside.
  final bool insideMargins;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: KitSpace.page - (insideMargins ? 2 * KitSpace.screen : 0),
      ),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
