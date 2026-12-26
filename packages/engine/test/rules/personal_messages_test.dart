import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:engine/src/rules/why_not.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `personal_messages.csv`: invented messages to one person that begin with a
/// greeting, and cards that sound like them. Each of the three sets was scored
/// once before the rules had seen it, and then used to improve them. So these
/// numbers are better than what a new set would show; `docs/TRACK_A.md` has
/// the honest ones.
void main() {
  final rules = DecisionRules(readRuleBook());
  final messages = <String>[];
  final cards = <String>[];
  final lines = File('test/rules/personal_messages.csv').readAsLinesSync();
  for (final line in lines.skip(1)) {
    final [_, answer, text] = splitCsvLine(line);
    (answer == 'message' ? messages : cards).add(text);
  }
  bool ticks(String text) => rules.decide(_as(text))!.tickedInAdvance;

  // Lower the number when the rules get better, never raise it.
  test('hardly any message to one person is ticked', () {
    expect(messages, hasLength(129));
    final ticked = messages.where(ticks);
    expect(
      ticked.length,
      lessThanOrEqualTo(0),
      reason: '\n${ticked.join('\n')}',
    );
  });

  test('cards that sound like messages keep their tick', () {
    expect(cards, hasLength(125));
    expect(cards.where(ticks).length, greaterThanOrEqualTo(112));
  });

  test('a message is on Take a look, and says why', () {
    const text = 'Good morning beta, your grandfather is better now.';
    expect(rules.decide(_as(text))!.shelf, Shelf.notSure);
    expect(rules.explain(_as(text)).reasons, contains(WhyNot.message));
  });

  test('a second file with a message in it is not ticked as a copy', () {
    final finding = rules.decide(
      _as(
        'Good night. Reached home, call me tomorrow.',
        repeat: const RepeatFacts(group: '1', sameBytes: true),
      ),
    );
    expect(finding!.tickedInAdvance, isFalse);
  });
}

ImageFacts _as(String text, {RepeatFacts? repeat}) => ImageFacts(
  item: MediaItem(
    id: '1',
    source: MediaSource.whatsapp,
    bytes: 100000,
    width: 1080,
    height: 1080,
    addedAt: _dayOf(text),
  ),
  text: text,
  repeat: repeat,
  safety: const SafetyFacts(
    hasCameraDetails: false,
    lookedTwice: true,
    look: ImageLook(flatShare: 0.8),
  ),
);

/// Festival cards arrive on the day of their festival.
DateTime _dayOf(String text) {
  if (text.contains(RegExp('Diwali|दीपावली'))) return DateTime(2026, 11, 8, 9);
  if (text.contains(RegExp('New Year|नया साल'))) return DateTime(2027, 1, 1, 9);
  if (text.contains('Sankranti')) return DateTime(2027, 1, 14, 9);
  return DateTime(2026, 6, 10, 9);
}
