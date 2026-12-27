import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `more_greetings.csv`: invented cards, and texts that open like cards but are
/// messages, notices, papers, offers, words of faith or wishes for one person.
/// Many are Marathi. The first set was used to improve the rules. The fresh one
/// was written before that and scored afterwards; `docs/TRACK_A.md` says what
/// it showed. Do not write a rule from it.
void main() {
  final rules = DecisionRules(readRuleBook());
  final texts = <String, List<(String, DateTime)>>{};
  for (final line in File(
    'test/rules/more_greetings.csv',
  ).readAsLinesSync().skip(1)) {
    final [set, answer, date, text] = splitCsvLine(line);
    texts.putIfAbsent('$set $answer', () => <(String, DateTime)>[]).add((
      text,
      DateTime.parse(date),
    ));
  }
  bool ticks((String, DateTime) card) =>
      rules.decide(_as(card.$1, card.$2))?.tickedInAdvance ?? false;

  // Lower a number when the rules get better, never raise it.
  const mayBeTicked = <String, int>{'first faith': 1};
  for (final MapEntry(key: kind, value: all) in texts.entries) {
    if (kind.endsWith('card')) continue;
    test('$kind: not ticked', () {
      final ticked = all.where(ticks);
      expect(
        ticked.length,
        lessThanOrEqualTo(mayBeTicked[kind] ?? 0),
        reason: ticked.join('\n'),
      );
    });
  }

  // Raise a number when the rules get better, never lower it.
  for (final (kind, atLeast) in <(String, int)>[
    ('first card', 16),
    ('fresh card', 12),
  ]) {
    test('$kind: most are ticked', () {
      expect(texts[kind]!.where(ticks).length, greaterThanOrEqualTo(atLeast));
    });
  }

  group('a birthday card', () {
    final day = DateTime(2026, 6, 10);
    bool ticked(String text) => ticks((text, day));

    test('with rare words is no card for one person', () {
      expect(ticked('Happy Birthday! Blow the candles and dance.'), isTrue);
    });

    // Each of these is one letter away from a word of cards.
    for (final name in ['Pranav', 'Kartik', 'Salman', 'Indira', 'Ali']) {
      test('for $name is one for one person', () {
        expect(ticked('Happy Birthday $name, stay happy always'), isFalse);
      });
    }
  });

  test('a price whose figures were not read is still a price', () {
    final offer = _as('Good evening! Dinner for two at ₹ only', DateTime(2026));
    expect(rules.decide(offer)!.shelf, Shelf.notSure);
  });
}

ImageFacts _as(String text, DateTime day) => ImageFacts(
  item: MediaItem(
    id: '1',
    source: MediaSource.whatsapp,
    bytes: 100000,
    width: 1080,
    height: 1080,
    addedAt: day,
  ),
  text: text,
  safety: const SafetyFacts(
    hasCameraDetails: false,
    lookedTwice: true,
    look: ImageLook(flatShare: 0.8),
  ),
);
