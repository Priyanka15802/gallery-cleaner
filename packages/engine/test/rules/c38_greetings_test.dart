import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `c38_greetings.csv` (C38, part 2): anniversaries with a number ("Happy 25th
/// Anniversary"), wishes for a weekday ("Have a wonderful Wednesday") and long
/// birthday cards, and messages, offers, invitations and notices that begin in
/// the same way. The set "first" was written before the rules were changed,
/// the set "fresh" at the same time, and not used to change them.
void main() {
  final rules = DecisionRules(readRuleBook());
  final texts = <String, List<(DateTime, String)>>{};
  for (final line in File(
    'test/rules/c38_greetings.csv',
  ).readAsLinesSync().skip(1)) {
    final [set, answer, date, text] = splitCsvLine(line);
    texts.putIfAbsent('$set $answer', () => <(DateTime, String)>[]).add((
      DateTime.parse('$date 09:00'),
      text,
    ));
  }
  bool ticks((DateTime, String) card) =>
      rules
          .decide(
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
          )
          ?.tickedInAdvance ??
      false;

  // Raise a number when the rules get better, never lower it.
  for (final (set, atLeast) in <(String, int)>[
    ('first', 13),
    ('second', 4),
    ('fresh', 7),
  ]) {
    test('$set: most cards are ticked', () {
      final cards = texts['$set card']!;
      final ticked = cards.where(ticks).length;
      // ignore: avoid_print
      print('$set greetings ticked: $ticked of ${cards.length}');
      expect(ticked, greaterThanOrEqualTo(atLeast));
    });
    test('$set: no message, offer, invitation or notice is ticked', () {
      final ticked = texts['$set other']!.where(ticks).map((c) => c.$2);
      expect(ticked, isEmpty);
    });
  }
}
