import 'package:flutter/widgets.dart';

import 'measures.dart';

/// Fades its child in and lets it rise a little, once. With less movement
/// asked for, the child is simply there.
class KitArrive extends StatelessWidget {
  const KitArrive({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: 1),
    duration: KitMotion.of(context, KitMotion.arrive),
    curve: KitMotion.curve,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, KitSpace.m * (1 - t)),
        child: child,
      ),
    ),
    child: child,
  );
}
