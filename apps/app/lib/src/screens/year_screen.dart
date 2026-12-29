import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../state/year_back.dart';
import '../widgets/share_card.dart';
import '../widgets/year_cards.dart';
import '../words.dart';

/// What one year brought, in numbers only, and one picture of it to share.
class YearScreen extends StatelessWidget {
  const YearScreen({required this.year, super.key});

  final YearBack year;

  static const double _gap = KitSpace.s + KitSpace.xs;

  /// All that stands on the picture.
  String _spoken(AppText text) {
    final (before, number, after) = text.yearSentence(year, mine: true);
    return <String>[
      text.yearTitleOf(year, mine: true),
      '$before $number $after',
      for (final fact
          in YearFact.counts(text, year) + YearFact.names(text, year))
        '${fact.large} ${fact.words}',
      text.appName,
      YearCard.siteAddress,
    ].join('. ');
  }

  /// Whether the longest word still fits on a card of half the width.
  static bool _fitBeside(BuildContext context, List<YearFact> facts) {
    final page = math.min(MediaQuery.sizeOf(context).width, KitSpace.page);
    final room = (page - 2 * KitSpace.screen - _gap) / 2 - 2 * KitSpace.m;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    final style = MediaQuery.boldTextOf(context)
        ? KitType.small.copyWith(fontWeight: FontWeight.bold)
        : KitType.small;
    final fits = facts.every((fact) {
      painter
        ..text = TextSpan(text: fact.words, style: style)
        ..layout();
      return painter.minIntrinsicWidth <= room;
    });
    painter.dispose();
    return fits;
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final counts = YearFact.counts(text, year);
    final names = YearFact.names(text, year);
    // Two beside each other, or one below the other with large text, and on a
    // narrow phone already with text a little larger than usual.
    final beside =
        KitType.isLarge(context) ||
            !_fitBeside(context, <YearFact>[
              // The last of three has a row for itself.
              ...counts.take(counts.length & ~1),
              ...names.take(names.length & ~1),
            ])
        ? 1
        : 2;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            KitSpace.screen,
            KitSpace.s,
            KitSpace.screen,
            KitSpace.pageEnd(context),
          ),
          child: KitPageWidth(
            insideMargins: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                KitHeading(
                  ofScreen: true,
                  child: Text(
                    text.yearTitleOf(year),
                    style: KitType.title,
                    // Already large. More would break "फॉरवर्डमधले" on a
                    // narrow phone.
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.7),
                  ),
                ),
                const SizedBox(height: KitSpace.m),
                YearHero(year),
                for (final facts in <List<YearFact>>[counts, names])
                  for (var i = 0; i < facts.length; i += beside)
                    Padding(
                      padding: const EdgeInsets.only(top: _gap),
                      child: _FactRow(facts.skip(i).take(beside).toList()),
                    ),
                const SizedBox(height: KitSpace.l),
                KitButton(
                  label: text.shareNow,
                  icon: Icons.share_rounded,
                  onPressed: () => showPicture(
                    context,
                    message: text.yearShareWhat,
                    spoken: _spoken(text),
                    picture: YearCard(year),
                  ),
                ),
                const SizedBox(height: KitSpace.m),
                Text(
                  text.yearCounted,
                  style: KitType.small.copyWith(
                    color: KitColors.of(context).textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cards beside each other, all as high as the highest.
class _FactRow extends StatelessWidget {
  const _FactRow(this.facts);

  final List<YearFact> facts;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: YearScreen._gap,
      children: <Widget>[
        for (final fact in facts)
          Expanded(
            child: MergeSemantics(
              child: Container(
                padding: const EdgeInsets.all(KitSpace.m),
                decoration: BoxDecoration(
                  color: fact.paper,
                  borderRadius: KitShape.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // A long name gets smaller, never broken.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        fact.large,
                        softWrap: false,
                        style: KitType.title.copyWith(color: fact.ink),
                      ),
                    ),
                    Text(
                      fact.words,
                      style: KitType.small.copyWith(color: fact.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
