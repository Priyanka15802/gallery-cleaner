import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../brand.g.dart';
import '../state/year_back.dart';
import '../words.dart';
import 'share_card.dart';

/// One thing that a year brought: a number, a day or a festival, with the words
/// below it, on paper as bright as the cards that came.
final class YearFact {
  const YearFact(this.large, this.words, this.paper, this.ink);

  final String large;
  final String words;
  final Color paper;
  final Color ink;

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _brown = Color(0xFF5B1D00);

  /// How many of each kind, without the one that the page begins with.
  static List<YearFact> counts(AppText text, YearBack year) {
    final counts = year.numbers.counts;
    YearFact? fact(
      Shelf shelf,
      String Function(int) words,
      Color paper,
      Color ink,
    ) => switch (counts[shelf]) {
      null || 0 => null,
      final count => YearFact(text.number(count), words(count), paper, ink),
    };
    return <YearFact>[
      if (!year.morningsFirst)
        ?fact(
          Shelf.goodMorning,
          text.yearMorningCards,
          const Color(0xFFFBE7A6),
          _brown,
        ),
      ?fact(
        Shelf.festivals,
        text.yearFestivals,
        const Color(0xFFD0355A),
        _white,
      ),
      ?fact(
        Shelf.birthdays,
        text.yearBirthdays,
        const Color(0xFFF3A6C0),
        const Color(0xFF5A0F2C),
      ),
      ?fact(
        Shelf.quotes,
        text.yearQuotes,
        const Color(0xFFBFE5F5),
        const Color(0xFF0E3A52),
      ),
    ];
  }

  /// The busiest day and the festival with the most, where they are known.
  static List<YearFact> names(AppText text, YearBack year) {
    if (!year.daysAreKnown) return const <YearFact>[];
    final numbers = year.numbers;
    final day = numbers.busiestDay;
    final festival = text.festivalOfYear(numbers.topFestivalKey);
    return <YearFact>[
      if (day != null && numbers.busiestDayCount >= YearBack.namedFrom)
        YearFact(
          text.dayOfYear(day),
          text.yearBusiestDay(text.number(numbers.busiestDayCount)),
          const Color(0xFFFFF3E2),
          _brown,
        ),
      if (festival != null && numbers.topFestivalCount >= YearBack.namedFrom)
        YearFact(
          festival,
          text.yearTopFestival(text.number(numbers.topFestivalCount)),
          const Color(0xFFF8D0B4),
          _brown,
        ),
    ];
  }
}

/// What the page and the picture begin with: a sentence with its number large
/// on a line of its own, on a yellow card with the sun and a glass of tea.
class YearHero extends StatelessWidget {
  const YearHero(this.year, {this.mine = false, super.key});

  final YearBack year;

  /// For the picture that is shared: says "me" instead of "you", and fits into
  /// the height it is given.
  final bool mine;

  static const Color paper = Color(0xFFF7C843);
  static const Color ink = Color(0xFF5B1D00);

  /// Room for the sun and the tea beside the words.
  static const double _aside = 64;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final (before, number, after) = text.yearSentence(year, mine: mine);
    final words = KitType.label.copyWith(color: ink);
    final sentence = Padding(
      padding: const EdgeInsetsDirectional.only(end: _aside),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(before, style: words),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              number,
              textScaler: TextScaler.noScaling,
              style: KitType.number.copyWith(
                fontSize: 92,
                height: 1,
                color: ink,
              ),
            ),
          ),
          Text(after, style: words),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: '$before $number $after',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: paper,
          borderRadius: KitShape.card,
        ),
        child: CustomPaint(
          painter: const _Morning(),
          child: Padding(
            padding: const EdgeInsets.all(KitSpace.m),
            child: mine ? _Fit(child: sentence) : sentence,
          ),
        ),
      ),
    );
  }
}

/// The sun in the upper corner, and a glass of tea in the lower one.
class _Morning extends CustomPainter {
  const _Morning();

  @override
  void paint(Canvas canvas, Size size) {
    Paint fill(int color) => Paint()..color = Color(color);
    canvas
      ..save()
      ..clipRRect(KitShape.card.toRRect(Offset.zero & size));
    final sun = Offset(size.width - 26, 22);
    canvas
      ..drawCircle(sun, 74, fill(0xFFF9D568))
      ..drawCircle(sun, 46, fill(0xFFEE7B4D));

    // A glass of 44 by 52, on the lower edge.
    canvas.translate(size.width - 66, size.height - 66);
    final glass = Path()
      ..moveTo(0, 0)
      ..lineTo(44, 0)
      ..lineTo(37, 52)
      ..lineTo(7, 52)
      ..close();
    canvas
      ..drawPath(glass, fill(0xFFFFF3E2))
      ..drawPath(
        Path()
          ..moveTo(3.4, 11)
          ..lineTo(40.6, 11)
          ..lineTo(35.4, 48)
          ..lineTo(8.6, 48)
          ..close(),
        fill(0xFFB5693A),
      )
      ..drawPath(
        Path()
          ..moveTo(14, -7)
          ..quadraticBezierTo(9, -13, 14, -19)
          ..quadraticBezierTo(19, -25, 14, -31)
          ..moveTo(29, -7)
          ..quadraticBezierTo(24, -13, 29, -19)
          ..quadraticBezierTo(34, -25, 29, -31),
        fill(0xFFFFF3E2)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_Morning old) => false;
}

/// The picture that is shared: counts, a day and a festival, the app's name and
/// its address. Never a photo, a person's name or a word from an image.
class YearCard extends StatelessWidget {
  const YearCard(this.year, {super.key});

  final YearBack year;

  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    const colors = KitColors.light;
    final counts = YearFact.counts(text, year);
    final names = YearFact.names(text, year);
    // The same picture for everyone, however large or bold their letters are.
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.noScaling, boldText: false),
      child: Container(
        width: ShareCard.size.width,
        height: ShareCard.size.height,
        color: colors.primary,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                text.yearTitleOf(year, mine: true),
                style: KitType.title.copyWith(color: colors.onPrimary),
              ),
            ),
            const SizedBox(height: _gap),
            Expanded(child: YearHero(year, mine: true)),
            // Four beside each other would be too narrow for their words.
            if (counts.length > 3) ...<Widget>[
              const SizedBox(height: _gap),
              SizedBox(height: 62, child: _row(counts.sublist(0, 2), 26)),
              const SizedBox(height: _gap),
              SizedBox(height: 62, child: _row(counts.sublist(2), 26)),
            ] else if (counts.isNotEmpty) ...<Widget>[
              const SizedBox(height: _gap),
              SizedBox(height: 82, child: _row(counts, 30)),
            ],
            if (names.isNotEmpty) ...<Widget>[
              const SizedBox(height: _gap),
              SizedBox(height: 74, child: _row(names, 22)),
            ],
            const SizedBox(height: _gap),
            Row(
              spacing: KitSpace.s,
              children: <Widget>[
                ClipRRect(
                  borderRadius: KitShape.picture,
                  child: Image.asset(
                    ShareCard.icon,
                    width: 28,
                    height: 28,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                Expanded(
                  child: Text(
                    text.appName,
                    style: KitType.small.copyWith(color: colors.onPrimary),
                  ),
                ),
                Text(
                  siteAddress,
                  style: KitType.small.copyWith(
                    fontSize: 14,
                    color: colors.primarySoft,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static final TextStyle _small = KitType.small.copyWith(
    fontSize: 13,
    height: 1.2,
  );

  static double _longestWord(String words) {
    final painter = TextPainter(
      text: TextSpan(text: words, style: _small),
      textDirection: TextDirection.ltr,
    )..layout();
    final width = painter.minIntrinsicWidth;
    painter.dispose();
    return width.ceilToDouble();
  }

  static Widget _row(List<YearFact> facts, double large) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: _gap,
    children: <Widget>[
      for (final fact in facts)
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fact.paper,
              borderRadius: KitShape.button,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: _Fit(
                least: _longestWord(fact.words),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        fact.large,
                        style: KitType.title.copyWith(
                          fontSize: large,
                          height: 1.2,
                          color: fact.ink,
                        ),
                      ),
                    ),
                    Text(fact.words, style: _small.copyWith(color: fact.ink)),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );

  /// The website without "https://", as people say it.
  static final String siteAddress = Uri.parse(Brand.siteUrl).host;
}

/// As wide as its place and at least as high. What needs more height gets a
/// little smaller, never cut.
class _Fit extends StatelessWidget {
  const _Fit({required this.child, this.least = 0});

  final Widget child;

  /// It is laid out at least so wide, so that no word is broken.
  final double least;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, place) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: math.max(least, place.maxWidth),
          maxWidth: math.max(least, place.maxWidth),
          minHeight: place.maxHeight,
        ),
        child: child,
      ),
    ),
  );
}
