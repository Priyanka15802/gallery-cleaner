import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

typedef _Row = ({String set, String answer, String look, String text});

void main() {
  final rules = DecisionRules(readRuleBook());
  final rows = <_Row>[
    for (final line in File(
      'test/rules/screenshots.csv',
    ).readAsLinesSync().skip(1))
      if (splitCsvLine(line) case [
        final set,
        final answer,
        final look,
        final text,
      ])
        (
          set: set,
          answer: answer,
          look: look,
          text: text.replaceAll(' | ', '\n'),
        ),
  ];

  bool isOfferedAs(_Row row, ImageLook look) =>
      rules.isOldScreenshot(_facts(row.text, look: look));
  bool isOffered(_Row row) => isOfferedAs(row, _looks[row.look]!);

  // Raise a number when the rules get better, never lower it. The first one was
  // 28 until a picture without a word that we know was left out.
  for (final (set, matter, harmless, atLeast) in <(String, int, int, int)>[
    ('first', 49, 41, 29),
    ('second', 38, 22, 14),
    ('third', 20, 0, 0),
    ('fourth', 18, 10, 9),
    ('fifth', 20, 10, 9),
    ('sixth', 20, 0, 0),
    ('seventh', 45, 22, 17),
    ('eighth', 40, 8, 8),
    ('ninth', 20, 0, 0),
  ]) {
    test('the $set set: nothing that matters is offered', () {
      final needed = rows.where((r) => r.set == set && r.answer != 'harmless');
      expect(needed, hasLength(matter));
      expect(<String>[
        for (final row in needed)
          if (_looks.values.any((look) => isOfferedAs(row, look))) row.text,
      ], isEmpty);
    });

    test('the $set set: most of the rest is offered', () {
      final rest = rows.where((r) => r.set == set && r.answer == 'harmless');
      final missed = <String>[
        for (final row in rest)
          if (!isOffered(row)) row.text.replaceAll('\n', ' | '),
      ];
      expect(rest, hasLength(harmless));
      printOnFailure(missed.join('\n'));
      expect(harmless - missed.length, greaterThanOrEqualTo(atLeast));
    });
  }

  group('nothing else is offered', () {
    const settings = 'Settings\nBluetooth\nDisplay and brightness';

    test('the same page is, when nothing is wrong', () {
      expect(rules.isOldScreenshot(_facts(settings)), isTrue);
    });

    test('an image from elsewhere', () {
      final facts = _facts(settings, source: MediaSource.whatsapp);
      expect(rules.isOldScreenshot(facts), isFalse);
    });

    test('the weather and a cricket score are no papers', () {
      for (final text in [
        'Pune\n31°\nPartly cloudy\nH:34° L:22°\nFeels like 33°',
        'IND 276/8 (50)\nENG 270/10 (49.3)\nIndia won by 6 runs\nScorecard',
      ]) {
        final facts = _facts(text);
        expect(rules.decide(facts), isNull, reason: text);
        expect(rules.isOldScreenshot(facts), isTrue, reason: text);
        // Not when a part of it could not be read, and not from a chat.
        final partly = _facts(text, hasUnreadWords: true);
        expect(rules.decide(partly)?.shelf, Shelf.protected, reason: text);
        final sent = _facts(text, source: MediaSource.whatsapp);
        expect(rules.decide(sent)?.shelf, Shelf.protected, reason: text);
      }
    });

    test('one with people, by a face or from behind', () {
      final face = FaceBox(left: .4, top: .4, right: .5, bottom: .5);
      expect(rules.isOldScreenshot(_facts(settings, faces: [face])), isFalse);
      expect(
        rules.isOldScreenshot(_facts(settings, showsPerson: true)),
        isFalse,
      );
    });

    test('one that nobody has looked at closely', () {
      final facts = _facts(settings, lookedTwice: false);
      expect(rules.isOldScreenshot(facts), isFalse);
      expect(rules.lookNeeded(facts), LookNeeded.own);
      expect(rules.lookNeeded(_facts(settings)), LookNeeded.none);
      // It would not be offered after that look either.
      final chat = _facts('Rohit\nonline\nkal aana', lookedTwice: false);
      expect(rules.lookNeeded(chat), LookNeeded.none);
    });

    test('a picture on which only the clock was read', () {
      for (final text in ['', '9:41', '9:41 5G 81%', '9:41\nwmmb']) {
        final facts = _facts(text, look: _looks['photo']!);
        expect(rules.isOldScreenshot(facts), isFalse, reason: text);
      }
      final game = _facts('9:41\nLevel 34', look: _looks['photo']!);
      expect(rules.isOldScreenshot(game), isTrue);
    });

    test('one that was not read, or not all of it', () {
      expect(rules.isOldScreenshot(_facts(null)), isFalse);
      expect(
        rules.isOldScreenshot(_facts(settings, hasUnreadWords: true)),
        isFalse,
      );
      expect(
        rules.isOldScreenshot(_facts(settings, seesUnreadWriting: true)),
        isFalse,
      );
    });

    test('one that looks like an image the person kept', () {
      expect(rules.isOldScreenshot(_facts(settings, looksKept: true)), isFalse);
    });

    test('one that is on a shelf', () {
      final facts = _facts('Good morning\nHave a nice day');
      expect(rules.decide(facts), isNotNull);
      expect(rules.isOldScreenshot(facts), isFalse);
    });
  });
}

const Map<String, ImageLook> _looks = <String, ImageLook>{
  'flat': ImageLook(flatShare: 0.85),
  'photo': ImageLook(flatShare: 0.2),
  // Too narrow a preview to say anything.
  'long': ImageLook.unknown,
};

ImageFacts _facts(
  String? text, {
  ImageLook look = const ImageLook(flatShare: 0.85),
  MediaSource source = MediaSource.screenshot,
  List<FaceBox> faces = const <FaceBox>[],
  bool showsPerson = false,
  bool hasUnreadWords = false,
  bool seesUnreadWriting = false,
  bool looksKept = false,
  bool lookedTwice = true,
}) => ImageFacts(
  item: MediaItem(
    id: '1',
    source: source,
    bytes: 100000,
    width: 1080,
    height: 2400,
    addedAt: DateTime(2026, 6, 9, 9),
  ),
  text: text,
  looksKept: looksKept,
  safety: SafetyFacts(
    hasCameraDetails: false,
    look: look,
    faces: faces,
    showsPerson: showsPerson,
    hasUnreadWords: hasUnreadWords,
    seesUnreadWriting: seesUnreadWriting,
    lookedTwice: lookedTwice,
  ),
);
