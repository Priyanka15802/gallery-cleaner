import 'package:flutter/widgets.dart';

import 'measures.dart';

/// Lets a number run from its last value to [count]. With less movement asked
/// for, it is simply the new one.
class KitCountUp extends StatelessWidget {
  const KitCountUp(this.count, {super.key, required this.builder});

  final int count;
  final Widget Function(BuildContext context, int count) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<int>(
    tween: IntTween(begin: count, end: count),
    duration: KitMotion.of(context, KitMotion.arrive),
    curve: KitMotion.curve,
    builder: (context, count, _) => builder(context, count),
  );
}
