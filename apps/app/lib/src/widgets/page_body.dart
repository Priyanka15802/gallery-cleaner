import 'package:material_ui/material_ui.dart';

/// Text at the top, buttons at the bottom, and scrolling when large text
/// needs more room than the phone has.
///
/// A single button never scrolls away, so a person sees at once how to go on.
class PageBody extends StatelessWidget {
  const PageBody({required this.children, this.actions = const [], super.key});

  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final stays = actions.length == 1;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: CustomScrollView(
              slivers: <Widget>[
                // The padding is inside, because around it the lower edge is
                // lost.
                SliverFillRemaining(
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
              ],
            ),
          ),
          if (stays)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: actions.single,
            ),
        ],
      ),
    );
  }
}
