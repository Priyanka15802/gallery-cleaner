import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The words over a screen or a part of one. Screen readers can jump from one
/// to the next.
class KitHeading extends StatelessWidget {
  const KitHeading({super.key, required this.child, this.ofScreen = false});

  final Widget child;

  /// Read out when the screen opens. For screens without a title in their bar,
  /// whose name nobody would hear otherwise.
  final bool ofScreen;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    namesRoute: ofScreen && namesScreens ? true : null,
    child: child,
  );

  /// The iPhone does not read a screen's name when it opens. The title in
  /// Flutter's own bar follows the same rule.
  static bool get namesScreens =>
      defaultTargetPlatform != TargetPlatform.iOS &&
      defaultTargetPlatform != TargetPlatform.macOS;
}
