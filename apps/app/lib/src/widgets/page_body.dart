import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Text at the top, buttons at the bottom, and scrolling when large text
/// needs more room than the phone has.
///
/// A single button never scrolls away, so a person sees at once how to go on.
class PageBody extends StatelessWidget {
  const PageBody({
    required this.children,
    this.actions = const [],
    this.beside,
    super.key,
  });

  final List<Widget> children;
  final List<Widget> actions;

  /// Shares the width with everything else, for a phone lying on its side.
  final Widget? beside;

  @override
  Widget build(BuildContext context) {
    final beside = this.beside;
    return SafeArea(
      child: beside == null
          ? _page()
          : Row(
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(KitSpace.l),
                    child: Center(child: beside),
                  ),
                ),
                Expanded(child: _page()),
              ],
            ),
    );
  }

  Widget _page() => LayoutBuilder(
    builder: (context, space) {
      final stays = actions.length == 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: CustomScrollView(
              slivers: <Widget>[
                // Keeps the page as narrow as the button below. Not inside, where
                // the height is guessed from the whole width of the screen.
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: math.max(
                      0,
                      (space.maxWidth - KitSpace.page) / 2,
                    ),
                  ),
                  // The other padding is inside, because around it the lower
                  // edge is lost.
                  sliver: SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(24, 24, 24, stays ? 0 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final child in children)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: child,
                            ),
                          const Spacer(),
                          if (!stays)
                            for (final action in actions)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: action,
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (stays)
            KitPageWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: actions.single,
              ),
            ),
        ],
      );
    },
  );
}
