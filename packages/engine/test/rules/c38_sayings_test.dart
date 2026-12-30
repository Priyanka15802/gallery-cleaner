import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `c38_sayings.csv` (C38): invented sayings without a heading such as
/// "Suvichar", and texts that sound like them but are adverts, messages,
/// notices or captions. The rules for a plain saying were written with the set
/// "first", and mended with "second" (part 3). The set "fresh" was written before that and scored once at the
/// end; `docs/input/c38_more_forwards.md` says what it showed. Do not write a
/// rule from it.
void main() {
  final rules = DecisionRules(readRuleBook());
  final texts = <String, List<String>>{};
  for (final line in File(
    'test/rules/c38_sayings.csv',
  ).readAsLinesSync().skip(1)) {
    final [set, answer, text] = splitCsvLine(line);
    texts.putIfAbsent('$set $answer', () => <String>[]).add(text);
  }
  Finding? decide(
    String text, {
    ImageLook look = _card,
    MediaSource source = MediaSource.whatsapp,
    bool showsPerson = false,
    bool seesUnread = false,
    bool hasCameraDetails = false,
  }) => rules.decide(
    ImageFacts(
      item: MediaItem(
        id: '1',
        source: source,
        bytes: 100000,
        width: 1080,
        height: 1080,
        addedAt: DateTime(2026, 6, 10, 9),
      ),
      text: text,
      safety: SafetyFacts(
        hasCameraDetails: hasCameraDetails,
        lookedTwice: true,
        look: look,
        showsPerson: showsPerson,
        seesUnreadWriting: seesUnread,
      ),
    ),
  );
  bool ticks(String text) => decide(text)?.tickedInAdvance ?? false;

  // Raise these when the rules get better, never lower them.
  test('first: most plain sayings on a card from a chat are ticked', () {
    final ticked = texts['first quote']!.where(ticks).length;
    // ignore: avoid_print
    print('first sayings ticked: $ticked of ${texts['first quote']!.length}');
    expect(ticked, greaterThanOrEqualTo(_firstAtLeast));
  });

  test('second: sayings with "today" or friends in them are ticked', () {
    final ticked = texts['second quote']!.where(ticks).length;
    expect(ticked, greaterThanOrEqualTo(3));
  });

  for (final set in <String>['first', 'second', 'faith', 'fresh']) {
    test('$set: no advert, message, notice or caption is ticked', () {
      final ticked = texts['$set other']!.where(ticks);
      expect(ticked, isEmpty);
    });
  }

  // Scored once, after the rules were written.
  test('fresh: most plain sayings are ticked', () {
    final ticked = texts['fresh quote']!.where(ticks).length;
    // ignore: avoid_print
    print('fresh sayings ticked: $ticked of ${texts['fresh quote']!.length}');
    expect(ticked, greaterThanOrEqualTo(_freshAtLeast));
  });

  test('a saying is not ticked on a photo, a screenshot, a page, with '
      'somebody on it, with unread writing or from outside a chat', () {
    for (final text in _plain) {
      expect(ticks(text), isTrue, reason: text);
      for (final found in <Finding?>[
        decide(text, look: ImageLook.unknown),
        decide(text, source: MediaSource.screenshot),
        decide(text, source: MediaSource.other),
        decide(text, source: MediaSource.camera),
        decide(text, showsPerson: true),
        decide(text, seesUnread: true),
        decide(text, hasCameraDetails: true),
        decide(text, look: _page),
      ]) {
        expect(found?.tickedInAdvance ?? false, isFalse, reason: text);
      }
    }
  });
}

const int _firstAtLeast = 23;
const int _freshAtLeast = 7;

const List<String> _plain = <String>[
  'Smile more, worry less',
  'Choose kindness every day',
  'Life is a long walk, not a quick race',
  'जिंदगी में धैर्य सबसे बड़ा साथी है',
  'Zindagi mein sabr rakho, waqt sab theek kar deta hai',
];

const ImageLook _card = ImageLook(flatShare: 0.8);
const ImageLook _page = ImageLook(
  flatShare: 0.8,
  isPlainAndLight: true,
  isPage: true,
);
