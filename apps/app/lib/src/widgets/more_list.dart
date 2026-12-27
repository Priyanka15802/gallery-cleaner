import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../state/places.dart';
import '../state/scan_controller.dart';
import '../state/year_back.dart';
import '../words.dart';

/// What stands under the shelves once a search is over: where the space
/// is, videos, screenshots and the year. One quiet list, because the shelves
/// matter more. Nothing at all when there is nothing to list.
class MoreList extends StatefulWidget {
  const MoreList({
    required this.places,
    required this.binBytes,
    required this.screenshots,
    required this.hasPro,
    required this.withYear,
    required this.onSpace,
    required this.onVideos,
    required this.onScreenshots,
    required this.onYear,
    super.key,
  });

  /// How many images came from each place. Null when not known, or when they
  /// say nothing about the phone.
  final Map<MediaSource, Place>? places;

  /// How large what this app moved to the bin is. It is in none of [places],
  /// but still on the phone.
  final int binBytes;

  /// Null when there are none, or not known.
  final Screenshots? screenshots;
  final bool hasPro;

  /// The search has seen everything, so that the year's numbers are right.
  final bool withYear;
  final VoidCallback onSpace;
  final VoidCallback onVideos;
  final VoidCallback onScreenshots;
  final ValueChanged<YearBack> onYear;

  @override
  State<MoreList> createState() => _MoreListState();
}

class _MoreListState extends State<MoreList> {
  YearBack? _year;

  @override
  void initState() {
    super.initState();
    if (widget.withYear) unawaited(_readYear());
  }

  @override
  void didUpdateWidget(MoreList old) {
    super.didUpdateWidget(old);
    if (widget.withYear && !old.withYear) unawaited(_readYear());
  }

  Future<void> _readYear() async {
    final scope = AppScope.of(context);
    try {
      final year = await readYearBack(scope.engine, scope.now());
      if (mounted) setState(() => _year = year);
    } on Exception {
      // The list does without.
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final pro = widget.hasPro ? null : text.proBadge;
    final year = widget.withYear ? _year : null;
    final places = widget.places ?? const <MediaSource, Place>{};
    final chatBytes = fromChats(places)?.bytes;
    final rows = <Widget>[
      if (addUp(places.values).count > 0)
        MoreRow(
          title: text.spaceTitle,
          detail: chatBytes == null
              ? null
              : <String>[
                  '${text.spaceChats}, ${text.size(chatBytes)}',
                  if (widget.binBytes > 0)
                    '${text.binTitle}, ${text.size(widget.binBytes)}',
                ].join('\n'),
          onTap: widget.onSpace,
        ),
      // Opening it asks for the videos, never before.
      if (AppScope.of(context).engine is VideoApi)
        MoreRow(title: text.videosTitle, mark: pro, onTap: widget.onVideos),
      if (widget.screenshots case final Screenshots found)
        MoreRow(
          title: text.screenshotsTitle,
          detail: text.screenshotsFound(
            found.count,
            text.number(found.count),
            text.size(found.bytes),
          ),
          mark: pro,
          onTap: widget.onScreenshots,
        ),
      if (year != null)
        MoreRow(
          title: text.yearTitleOf(year),
          onTap: () => widget.onYear(year),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return KitArrive(
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: KitShape.card,
          side: BorderSide(color: colors.outlineSoft),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (i, row) in rows.indexed) ...<Widget>[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: KitSpace.m,
                  endIndent: KitSpace.m,
                  color: colors.outlineSoft,
                ),
              row,
            ],
          ],
        ),
      ),
    );
  }
}

/// One line of [MoreList]. Smaller than a shelf, and without pictures.
class MoreRow extends StatelessWidget {
  const MoreRow({
    required this.title,
    required this.onTap,
    this.detail,
    this.mark,
    super.key,
  });

  final String title;
  final String? detail;

  /// The name of the paid version, in quiet letters.
  final String? mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    final large = KitType.isLarge(context);
    final quiet = KitType.small.copyWith(color: colors.textMuted);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: KitSpace.m,
                vertical: KitSpace.s,
              ),
              child: Row(
                spacing: KitSpace.s,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: KitType.label.copyWith(color: colors.text),
                        ),
                        if (detail case final String detail)
                          Text(detail, style: quiet),
                        // Large words need the whole width.
                        if (large && mark != null) Text(mark!, style: quiet),
                      ],
                    ),
                  ),
                  if (!large && mark != null) Text(mark!, style: quiet),
                  Icon(Icons.chevron_right_rounded, color: colors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
