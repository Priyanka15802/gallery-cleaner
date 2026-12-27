import 'package:flutter/widgets.dart';

import 'colors.dart';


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

  /// The widest a page of text gets, its margins included. On a tablet longer
  /// lines would be hard to read.
  static const double page = 600;

  /// A phone lying on its side: wide, with little height.
  static bool isSideways(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.height < 500 && size.width > size.height;
  }

  /// The room below the last thing on a page that scrolls. The page itself goes
  /// on to the lower edge of the phone, behind the line for going home.
  static double pageEnd(BuildContext context) =>
      l + MediaQuery.paddingOf(context).bottom;

  /// The smallest size of anything a person can press.
  static const double touch = 48;
}

/// Corners. Pictures are the least round, controls the most.
abstract final class KitShape {
  static const picture = BorderRadius.all(Radius.circular(8));
  static const card = BorderRadius.all(Radius.circular(20));
  static const button = BorderRadius.all(Radius.circular(16));
  static const sheet = BorderRadius.vertical(top: Radius.circular(28));

  /// A thin line on the edge of a picture. Without it, a photo of a paper has no
  /// edge at all on a white card. Seen through, so it is quiet on any picture.
  static BoxDecoration pictureEdge(KitColors colors) => BoxDecoration(
    borderRadius: picture,
    border: Border.all(color: colors.text.withValues(alpha: 0.14)),
  );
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
