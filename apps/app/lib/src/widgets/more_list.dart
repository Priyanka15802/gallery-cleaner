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
/// is, posters, news and the year. One quiet list, because the shelves matter
/// more. Nothing at all when there is nothing to list.
class MoreList extends StatefulWidget {
  const MoreList({
    required this.places,
    required this.posters,
    required this.newsTips,
    required this.withYear,
    required this.onSpace,
    required this.onPosters,
    required this.onNewsTips,
    required this.onYear,
    super.key,
  });

  /// How many images came from each place. Null when not known, or when they
  /// say nothing about the phone.
  final Map<MediaSource, Place>? places;

  /// Null when there are none, or not known.
  final PosterSummary? posters;

  /// News, tips and messages (C51). Null when there are none, or not known.
  final NewsSummary? newsTips;

  /// The search has seen everything, so that the year's numbers are right.
  final bool withYear;
  final VoidCallback onSpace;
  final VoidCallback onPosters;
  final VoidCallback onNewsTips;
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
    final year = widget.withYear ? _year : null;
    final places = widget.places ?? const <MediaSource, Place>{};
    final rows = <Widget>[
      if (addUp(places.values).count > 0)
        MoreRow(title: text.spaceTitle, onTap: widget.onSpace),
      if (widget.posters case final PosterSummary found)
        MoreRow(
          title: text.postersTitle,
          detail: text.size(found.bytes),
          onTap: widget.onPosters,
        ),
      if (widget.newsTips case final NewsSummary found)
        MoreRow(
          title: text.newsTitle,
          detail: text.size(found.bytes),
          onTap: widget.onNewsTips,
        ),
      if (year != null)
        MoreRow(
          title: text.yearTitleOf(year),
          onTap: () => widget.onYear(year),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return KitArrive(child: MoreCard(rows));
  }
}

/// The person's own photos and videos, below everything from chats (B78).
/// Nothing in them is ticked in advance but an extra copy of a video.
class OwnList extends StatelessWidget {
  const OwnList({
    required this.screenshots,
    required this.photos,
    required this.look,
    required this.onVideos,
    required this.onScreenshots,
    required this.onAlike,
    required this.onBlurred,
    super.key,
  });

  /// Null when there are none, or not known.
  final Screenshots? screenshots;

  /// Null when not known.
  final OwnPhotos? photos;

  /// Null once every photo was seen.
  final OwnPhotosLook? look;
  final VoidCallback onVideos;
  final VoidCallback onScreenshots;
  final VoidCallback onAlike;
  final VoidCallback onBlurred;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    // The look finds more and more. So its two lines are the last, and nothing
    // below them moves when one of them goes because there was nothing.
    MoreRow? found(String title, int count, int bytes, VoidCallback onTap) =>
        count == 0 && look == null
        ? null
        : MoreRow(
            title: title,
            detail: count == 0 ? text.ownLooking : text.size(bytes),
            onTap: onTap,
          );
    final rows = <Widget>[
      // Opening it asks for the videos, never before.
      if (AppScope.of(context).engine is VideoApi)
        MoreRow(title: text.videosTitle, onTap: onVideos),
      if (screenshots case final Screenshots found)
        MoreRow(
          title: text.screenshotsTitle,
          detail: text.size(found.bytes),
          onTap: onScreenshots,
        ),
      if (photos case (:final alike, :final blurred)) ...<Widget>[
        ?found(text.alikeTitle, alike.count, alike.bytes, onAlike),
        ?found(text.blurredTitle, blurred.count, blurred.bytes, onBlurred),
      ],
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return KitArrive(child: MoreCard(rows));
  }
}

/// Lines like those of [MoreList] on one quiet card.
class MoreCard extends StatelessWidget {
  const MoreCard(this.rows, {super.key});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    return Material(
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
    );
  }
}

/// One line of [MoreList]. Smaller than a shelf, and without pictures.
class MoreRow extends StatelessWidget {
  const MoreRow({
    required this.title,
    required this.onTap,
    this.detail,
    super.key,
  });

  final String title;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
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
                      ],
                    ),
                  ),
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
