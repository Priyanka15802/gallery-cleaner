import 'dart:async';
import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../words.dart';
import 'thumbnail.dart';

/// The top of Your forwards until the first clean: first where finds show up,
/// then the first images that can be cleared, with one button to them. When
/// there are too few of those for long, it leads to what there is to look at.
///
/// It is as tall while it waits as when it is ready, so that no shelf moves
/// away under a finger.
class FirstWin extends StatefulWidget {
  const FirstWin({
    required this.ready,
    this.look,
    required this.pictures,
    this.sources,
    required this.onOpen,
    super.key,
  });

  /// The shelf to begin with. Null while there is none yet.
  final ShelfSummary? ready;

  /// The shelf to look at while none is [ready]. Its images may not be ticked,
  /// so the words promise only that they are there.
  final ShelfSummary? look;

  /// Ids of images found so far.
  final List<String> pictures;
  final ValueChanged<Shelf> onOpen;

  /// How many images came from each place. Null when not known.
  final Map<MediaSource, int>? sources;

  @override
  State<FirstWin> createState() => _FirstWinState();
}

class _FirstWinState extends State<FirstWin> {
  static const double _between = KitSpace.xs;

  /// Already large. More would leave little room for the pictures.
  static TextScaler _titleScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.7);

  @override
  void didUpdateWidget(FirstWin old) {
    super.didUpdateWidget(old);
    final offer = widget.ready ?? widget.look;
    final before = widget.ready == null ? old.look ?? old.ready : old.ready;
    if (offer == null || before != null) return;
    // Once each. A live region would speak again when the number grows.
    final text = AppText.of(context);
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        widget.ready == null
            ? _lookTitle(text, offer.count)
            : text.firstReady(text.number(offer.tickedCount)),
        Directionality.of(context),
      ),
    );
  }

  static String _lookTitle(AppText text, int count) =>
      text.firstLook(count, text.number(count));

  /// The height of a title with a line below it.
  double _height(
    BuildContext context,
    double width,
    String title,
    String line,
  ) {
    double of(String words, TextStyle style, TextScaler scale) {
      final painter = TextPainter(
        text: TextSpan(
          text: words,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: scale,
        locale: Localizations.maybeLocaleOf(context),
      )..layout(maxWidth: width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    return of(title, KitType.heading, _titleScale(context)) +
        _between +
        of(line, KitType.body, MediaQuery.textScalerOf(context));
  }

  static const Set<MediaSource> _chats = <MediaSource>{
    MediaSource.whatsapp,
    MediaSource.whatsappBusiness,
    MediaSource.telegram,
  };

  /// What is there, as soon as it is known.
  String _waitingLine(AppText text) {
    final sources = widget.sources ?? const <MediaSource, int>{};
    var all = 0;
    var chats = 0;
    for (final MapEntry(key: source, value: count) in sources.entries) {
      all += count;
      if (_chats.contains(source)) chats += count;
    }
    if (all < 2) return text.firstWaiting;
    // An iPhone does not tell where most images came from, so the number from
    // chats would be too small.
    return chats == 0 || defaultTargetPlatform == TargetPlatform.iOS
        ? text.firstInAll(text.number(all))
        : text.firstFromChats(text.number(all), text.number(chats));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final ready = widget.ready;
    final look = widget.look;
    final open = (ready ?? look)?.shelf;
    final waiting = _waitingLine(text);

    String line(Shelf shelf, int bytes) =>
        '${text.shelf(shelf)}, ${text.size(bytes)}';
    Widget words(String title, String line) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _between,
      children: <Widget>[
        KitHeading(
          child: Text(
            title,
            style: KitType.heading.copyWith(color: colors.onPrimarySoft),
            textScaler: _titleScale(context),
          ),
        ),
        Text(line, style: KitType.body.copyWith(color: colors.onPrimarySoft)),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(KitSpace.m),
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: KitShape.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: KitSpace.m,
        children: <Widget>[
          LayoutBuilder(
            builder: (context, space) {
              final width = space.maxWidth;
              // Room for whatever may stand here before the first clean.
              final room = <double>[
                for (final line in <String>[
                  text.firstWaiting,
                  text.firstFromChats(text.number(88888), text.number(88888)),
                ])
                  _height(context, width, text.scanLooking, line),
                for (final shelf in const <Shelf>[
                  Shelf.goodMorning,
                  Shelf.copies,
                ])
                  _height(
                    context,
                    width,
                    text.firstReady(text.number(8888)),
                    line(shelf, 888000000),
                  ),
                for (final shelf in const <Shelf>[
                  Shelf.goodMorning,
                  Shelf.copies,
                  Shelf.notSure,
                ])
                  _height(
                    context,
                    width,
                    _lookTitle(text, 8888),
                    line(shelf, 888000000),
                  ),
              ].reduce(math.max);
              return ConstrainedBox(
                constraints: BoxConstraints(minHeight: room),
                // With keys, so that no number counts from one shelf's or one
                // kind's to another's.
                child: ready != null
                    ? KitCountUp(
                        ready.tickedCount,
                        key: const ValueKey<String>('ready'),
                        builder: (context, count) => words(
                          text.firstReady(text.number(count)),
                          line(ready.shelf, ready.tickedBytes),
                        ),
                      )
                    : look != null
                    ? KitCountUp(
                        look.count,
                        key: ValueKey<Shelf>(look.shelf),
                        builder: (context, count) => words(
                          _lookTitle(text, count),
                          line(look.shelf, look.bytes),
                        ),
                      )
                    : words(text.scanLooking, waiting),
              );
            },
          ),
          KitPictureRow(<Widget>[
            for (final id in widget.pictures)
              Thumbnail(id, key: ValueKey<String>(id)),
          ], showPlaces: true),
          // There from the start, for the same reason.
          KitButton(
            label: text.firstSee,
            spoken: open == null
                ? null
                : '${text.firstSee}. ${text.shelf(open)}',
            onPressed: open == null ? null : () => widget.onOpen(open),
          ),
        ],
      ),
    );
  }
}
