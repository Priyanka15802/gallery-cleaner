import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:engine/src/rules/why_not.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `long_greetings.csv`: invented cards with a whole thought after the
/// greeting, and personal messages that begin in the same way. It was written
/// for A30, and nothing in the rules was changed to fit it. Do not write a rule
/// from it.
void main() {
  final rules = DecisionRules(readRuleBook());
  final seen = <String, List<Explanation>>{};
  for (final line in File(
    'test/rules/long_greetings.csv',
  ).readAsLinesSync().skip(1)) {
    final [answer, text] = splitCsvLine(line);
    seen
        .putIfAbsent(answer, () => <Explanation>[])
        .add(rules.explain(_as(text)));
  }
  final cards = seen['card']!;
  final messages = seen['message']!;

  test('most long cards are ticked', () {
    expect(cards, hasLength(65));
    expect(cards.where((e) => e.isTicked).length, greaterThanOrEqualTo(52));
  });

  test('unfamiliar words hold back few of them', () {
    final held = cards.where((e) => e.reasons.contains(WhyNot.unfamiliar));
    expect(held.length, lessThanOrEqualTo(2));
  });

  // A known gap, reported in docs/input/for_track_a.md: none of these should
  // be ticked. Lower the number when the rules get better, never raise it.
  test('no more personal messages are ticked than before', () {
    expect(messages, hasLength(35));
    expect(messages.where((e) => e.isTicked).length, lessThanOrEqualTo(24));
  });
}

ImageFacts _as(String text) => ImageFacts(
  item: MediaItem(
    id: '1',
    source: MediaSource.whatsapp,
    bytes: 100000,
    width: 1080,
    height: 1080,
    addedAt: text.contains('Diwali')
        ? DateTime(2026, 11, 8, 9)
        : DateTime(2026, 6, 10, 9),
  ),
  text: text,
  safety: const SafetyFacts(
    hasCameraDetails: false,
    lookedTwice: true,
    look: ImageLook(flatShare: 0.8),
  ),
);
