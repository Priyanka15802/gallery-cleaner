import 'package:flutter/widgets.dart';

/// Around a bar that never scrolls away. Its letters grow to double and no
/// further: an iPhone goes on to more than three times, and then the bar would
/// leave no room for what it stands under.
class KitBarText extends StatelessWidget {
  const KitBarText({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: 2, child: child);
}
