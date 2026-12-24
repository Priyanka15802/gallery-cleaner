import 'package:material_ui/material_ui.dart';

/// Text at the top, buttons at the bottom, and scrolling when large text
/// needs more room than the phone has.
class PageBody extends StatelessWidget {
  const PageBody({required this.children, this.actions = const [], super.key});

  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: CustomScrollView(
      slivers: <Widget>[
        // The padding is inside, because around it the lower edge is lost.
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final child in children)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: child,
                  ),
                const Spacer(),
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
  );
}
