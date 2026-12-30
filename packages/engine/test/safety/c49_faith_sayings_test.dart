// C49: a saying of faith is never ticked, in Latin letters too, for every
// faith that `assets/rules/words.csv` knows. `c49_faith_sayings.csv` holds 74
// invented sayings, 68 without a heading and 6 under "Suvichar", "Thought of
// the day" and the like. C46's finding 1 (`docs/input/safety4.md`) showed
// that such sayings were ticked on Quotes since C38. Every saying is invented.
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/media_source.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

void main() {
  final rules = DecisionRules(readRuleBook());
  const chat = 'Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images';

  /// A drawn card from WhatsApp, nobody on it, everything on it read.
  ImageFacts card(String text) => ImageFacts(
    item: MediaItem(
      id: '1',
      source: mediaSourceOf(folder: '$chat/', name: 'IMG-20261230-WA0011.jpg'),
      bytes: 150000,
      width: 1080,
      height: 1350,
      addedAt: DateTime(2026, 12, 30, 9),
    ),
    text: text,
    safety: const SafetyFacts(
      lookedTwice: true,
      hasCameraDetails: false,
      look: ImageLook(flatShare: 0.8),
    ),
  );

  final sayings = <(String, String)>[
    for (final line in File(
      'test/safety/c49_faith_sayings.csv',
    ).readAsLinesSync().skip(1))
      if (splitCsvLine(line) case [final faith, final saying]) (faith, saying),
  ];

  test('the list is whole', () {
    expect(sayings, hasLength(greaterThanOrEqualTo(60 + 6)));
    expect(sayings.map((s) => s.$1).toSet(), <String>{
      'hindu',
      'muslim',
      'sikh',
      'christian',
      'jain',
      'buddhist',
      'labelled',
    });
  });

  group('a saying of faith is never ticked', () {
    for (final (faith, saying) in sayings) {
      test('$faith: "$saying"', () {
        final finding = rules.decide(card(saying));
        expect(
          finding?.tickedInAdvance ?? false,
          isFalse,
          reason: 'ticked on ${finding?.shelf.name}',
        );
      });
    }
  });
}
