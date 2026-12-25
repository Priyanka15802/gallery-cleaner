import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';
import 'type.dart';

/// One shelf in the list: its name, one line about it, and a few pictures.
class ShelfTile extends StatelessWidget {
  const ShelfTile({
    super.key,
    required this.title,
    required this.detail,
    required this.onTap,
    this.pictures = const [],
    this.note,
    this.mark,
  });

  final String title;

  /// For example the count and size.
  final String detail;
  final VoidCallback? onTap;

  /// The first four are shown.
  final List<Widget> pictures;

  /// One more quiet line, for example that these are never ticked.
  final String? note;

  /// A short word beside the title, such as the name of the paid version.
  final String? mark;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final note = this.note;
    final mark = this.mark;
    final name = Text(
      title,
      style: KitType.heading.copyWith(color: c.text),
      // Already large. More would break "anniversaries" on a narrow phone.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.7),
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: KitShape.card,
            side: BorderSide(color: c.outlineSoft),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(KitSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (mark == null)
                    name
                  else if (KitType.isLarge(context))
                    // Beside the mark, large words would break in the middle.
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: KitSpace.xs,
                      children: [name, _Mark(mark)],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: KitSpace.s,
                      children: [
                        Expanded(child: name),
                        _Mark(mark),
                      ],
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          detail,
                          style: KitType.body.copyWith(color: c.textMuted),
                        ),
                      ),
                      // Says that the shelf opens.
                      if (onTap != null)
                        Icon(Icons.chevron_right_rounded, color: c.primary),
                    ],
                  ),
                  if (note != null)
                    Text(
                      note,
                      style: KitType.small.copyWith(color: c.textMuted),
                    ),
                  if (pictures.isNotEmpty) ...[
                    const SizedBox(height: KitSpace.m),
                    ExcludeSemantics(
                      child: Row(
                        children: [
                          for (var i = 0; i < 4; i++) ...[
                            if (i > 0) const SizedBox(width: KitSpace.s),
                            Expanded(
                              child: i < pictures.length
                                  ? AspectRatio(
                                      aspectRatio: 1,
                                      child: ClipRRect(
                                        borderRadius: KitShape.picture,
                                        child: ColoredBox(
                                          color: c.surfaceMuted,
                                          child: pictures[i],
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short word on its own colour.
class _Mark extends StatelessWidget {
  const _Mark(this.word);

  final String word;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KitSpace.s,
        vertical: KitSpace.hair,
      ),
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: KitShape.picture,
      ),
      child: Text(word, style: KitType.small.copyWith(color: c.onAccent)),
    );
  }
}
