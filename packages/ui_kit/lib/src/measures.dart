import 'package:flutter/widgets.dart';

/// Distances.
abstract final class KitSpace {
  static const double hair = 2;
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// The side margin of every screen.
  static const double screen = 20;

  /// The smallest size of anything a person can press.
  static const double touch = 48;
}

/// Corners. Pictures are the least round, controls the most.
abstract final class KitShape {
  static const picture = BorderRadius.all(Radius.circular(8));
  static const card = BorderRadius.all(Radius.circular(20));
  static const button = BorderRadius.all(Radius.circular(16));
  static const sheet = BorderRadius.vertical(top: Radius.circular(28));
}

/// Time and movement.
abstract final class KitMotion {
  /// A tick, a press.
  static const quick = Duration(milliseconds: 120);

  /// Something changes place or size.
  static const move = Duration(milliseconds: 260);

  /// A shelf arrives.
  static const arrive = Duration(milliseconds: 420);

  static const Curve curve = Curves.easeOutCubic;

  /// Gives [wanted], or no time at all when the person asked the phone for
  /// less movement.
  static Duration of(BuildContext context, Duration wanted) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : wanted;
}
