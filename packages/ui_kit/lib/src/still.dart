import 'package:flutter/widgets.dart';

/// Says whether the moments that move should stand still.
///
/// They do when the person asked the phone for less movement, and while the
/// app above says the phone is tired: its battery is low or it is warm. Then
/// nothing that only decorates may cost the phone a frame.
class KitStill extends InheritedWidget {
  const KitStill({super.key, required this.tired, required super.child});

  /// The battery is low or the phone is warm.
  final bool tired;

  /// True when what only decorates should not move.
  static bool of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      (context.dependOnInheritedWidgetOfExactType<KitStill>()?.tired ?? false);

  @override
  bool updateShouldNotify(KitStill oldWidget) => tired != oldWidget.tired;
}
