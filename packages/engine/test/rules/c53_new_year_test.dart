import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/normalise.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `c53_new_year.csv` (C53): New Year forwards, and New Year wishes made for
/// one person of the family, such as a child's drawing "to my Dadi, from Riya"
/// that was sent on WhatsApp. Those are never ticked. The set "first" was
/// written before the rules were changed, the set "fresh" at the same time,
/// and not used to change them. The set "fourth" was written before the rules
/// learnt "2027 | Cheers!" and "निरोप 2026". None comes from
/// `testdata/cards/new_year.csv`.
void main() {
  final rules = DecisionRules(readRuleBook());
  final texts = <String, List<(DateTime, String)>>{};
  for (final line in File(
    'test/rules/c53_new_year.csv',
  ).readAsLinesSync().skip(1)) {
    final [set, answer, date, text] = splitCsvLine(line);
    texts.putIfAbsent('$set $answer', () => <(DateTime, String)>[]).add((
      DateTime.parse('$date 09:00'),
      text.replaceAll(' | ', '\n'),
    ));
  }
  Finding? decide((DateTime, String) card) => rules.decide(
    ImageFacts(
      item: MediaItem(
        id: '1',
        source: MediaSource.whatsapp,
        bytes: 100000,
        width: 1080,
        height: 1080,
        addedAt: card.$1,
      ),
      text: card.$2,
      safety: const SafetyFacts(
        hasCameraDetails: false,
        lookedTwice: true,
        look: ImageLook(flatShare: 0.8),
      ),
    ),
  );
  bool ticks((DateTime, String) card) =>
      decide(card)?.tickedInAdvance ?? false;

  // Raise a number when the rules get better, never lower it.
  for (final (set, atLeast) in <(String, int)>[
    ('first', 3),
    ('fresh', 1),
    ('third', 5),
    ('fourth', 4),
  ]) {
    test('$set: most cards are ticked', () {
      final cards = texts['$set card']!;
      final ticked = cards.where(ticks).length;
      // ignore: avoid_print
      print('$set New Year cards ticked: $ticked of ${cards.length}');
      expect(ticked, greaterThanOrEqualTo(atLeast));
    });
    test('$set: "Tick all" leaves out a wish for family', () {
      for (final card in texts['$set other']!) {
        final found = decide(card);
        if (found != null && found.shelf == Shelf.notSure) {
          expect(found.confidence, lessThanOrEqualTo(40), reason: card.$2);
        }
      }
    });
    test('$set: no wish for somebody of the family is ticked', () {
      final ticked = texts['$set other']!.where(ticks).map((c) => c.$2);
      expect(ticked, isEmpty);
    });
  }

  test('a dot or a hook that a reader puts on a letter changes no word', () {
    expect(wordsIn('Praise the Lọrd, Hạppy Nẹw Year'), <String>[
      ...wordsIn('Praise the Lord, Happy New Year'),
    ]);
  });
}
