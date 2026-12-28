import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';
import 'picture_row.dart';
import 'room.dart';
import 'type.dart';

/// One shelf in the list: its name, one line about it, and a few pictures.
class ShelfTile extends StatelessWidget {
  const ShelfTile({
    super.key,
    required this.title,
    required this.detail,
    this.detailRoom = const [],
    required this.onTap,
    this.pictures = const [],
    this.note,
    this.mark,
    this.news,
  });

  final String title;

  /// For example the count and size.
  final String detail;

  /// The longest that [detail] can become while it changes.
  final List<String> detailRoom;
  final VoidCallback? onTap;

  /// The first four are shown. With keys, a new one slides in.
  final List<Widget> pictures;

  /// One more quiet line, for example that these are never ticked.
  final String? note;

  /// A short word beside the title, such as the name of the paid version.
  final String? mark;

  /// How many are new since the last time, in a few words.
  final String? news;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final note = this.note;
    final mark = this.mark;
    final news = this.news == null
        ? null
        : Text(this.news!, style: KitType.label.copyWith(color: c.primary));
    final large = KitType.isLarge(context);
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
                  else if (large)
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
                    spacing: KitSpace.xs,
                    children: [
                      Expanded(
                        child: KitRoom(
                          detail,
                          room: detailRoom,
                          style: KitType.body.copyWith(color: c.textMuted),
                        ),
                      ),
                      if (!large) ?news,
                      // Says that the shelf opens.
                      if (onTap != null)
                        Icon(Icons.chevron_right_rounded, color: c.primary),
                    ],
                  ),
                  // Beside the line above, large words would break it.
                  if (large) ?news,
                  if (note != null)
                    Text(
                      note,
                      style: KitType.small.copyWith(color: c.textMuted),
                    ),
                  if (pictures.isNotEmpty) ...[
                    const SizedBox(height: KitSpace.m),
                    KitPictureRow(pictures),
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
