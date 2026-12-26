import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `papers.csv`: the words of invented papers, and cards that sound like them.
/// Each of the three sets was scored once before the rules had seen it. The
/// first two were then used to improve them, the third was not.
///
/// Only the words count here. On a phone the look of a page protects as well.
void main() {
  final rules = DecisionRules(readRuleBook());
  final papers = <String, List<String>>{};
  final cards = <String>[];
  final lines = File('test/rules/papers.csv').readAsLinesSync();
  for (final line in lines.skip(1)) {
    final [set, answer, text] = splitCsvLine(line);
    answer == 'card'
        ? cards.add(text)
        : papers.putIfAbsent(set, () => <String>[]).add(text);
  }
  bool isPaper(String text) =>
      rules
          .decide(_as(text, isCard: false))
          ?.guards
          .any(DecisionRules.papers.contains) ??
      false;

  // Raise a number when the rules get better, never lower it.
  for (final (set, all, atLeast) in <(String, int, int)>[
    ('first', 48, 48),
    ('second', 42, 41),
    ('third', 31, 24),
  ]) {
    test('papers of the $set set are on Kept safe', () {
      final missed = papers[set]!.where((p) => !isPaper(p)).toList();
      expect(papers[set], hasLength(all));
      expect(
        all - missed.length,
        greaterThanOrEqualTo(atLeast),
        reason: '\n${missed.join('\n')}',
      );
    });
  }

  test('greetings that sound like papers keep their tick', () {
    final ticked = cards.where(
      (c) => rules.decide(_as(c, isCard: true))?.tickedInAdvance ?? false,
    );
    expect(cards, hasLength(40));
    expect(ticked.length, greaterThanOrEqualTo(17));
  });

  test('a quote with figures is not a paper', () {
    expect(
      isPaper('90 seconds of anger can cost 9 years of friendship.'),
      isFalse,
    );
    expect(isPaper('Success is 1% talent and 99% hard work.'), isFalse);
  });
}

ImageFacts _as(String text, {required bool isCard}) => ImageFacts(
  item: MediaItem(
    id: '1',
    source: MediaSource.whatsapp,
    bytes: 100000,
    width: 1080,
    height: 1080,
    addedAt: text.contains('New Year')
        ? DateTime(2027, 1, 1, 9)
        : text.contains('Diwali')
        ? DateTime(2026, 11, 8, 9)
        : DateTime(2026, 6, 14, 9),
  ),
  text: text,
  safety: SafetyFacts(
    hasCameraDetails: false,
    lookedTwice: true,
    look: isCard ? const ImageLook(flatShare: 0.8) : ImageLook.unknown,
  ),
);
