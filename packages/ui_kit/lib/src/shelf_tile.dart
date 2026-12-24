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
    return MergeSemantics(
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: KitType.heading.copyWith(color: c.text),
                      ),
                    ),
                    if (mark != null) ...[
                      const SizedBox(width: KitSpace.s),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KitSpace.s,
                          vertical: KitSpace.hair,
                        ),
                        decoration: BoxDecoration(
                          color: c.accent,
                          borderRadius: KitShape.picture,
                        ),
                        child: Text(
                          mark,
                          style: KitType.small.copyWith(color: c.onAccent),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(detail, style: KitType.body.copyWith(color: c.textMuted)),
                if (note != null)
                  Text(note, style: KitType.small.copyWith(color: c.textMuted)),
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
    );
  }
}
