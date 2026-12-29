import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `plain_cards.csv`: invented sayings without a heading, birthday cards with a
/// name, and texts that sound like them but are adverts, notices, messages or
/// for the family. The rules were improved with the first three sets. The fresh
/// one was written last and scored once; `docs/TRACK_A.md` says what it showed.
/// Do not write a rule from it.
void main() {
  final rules = DecisionRules(readRuleBook());
  final texts = <String, List<String>>{};
  for (final line in File(
    'test/rules/plain_cards.csv',
  ).readAsLinesSync().skip(1)) {
    final [set, answer, text] = splitCsvLine(line);
    texts.putIfAbsent('$set $answer', () => <String>[]).add(text);
  }
  Finding? decide(
    String text, {
    ImageLook look = _card,
    MediaSource source = MediaSource.whatsapp,
    bool isCopy = false,
    bool showsPerson = false,
    bool seesUnread = false,
  }) => rules.decide(
    ImageFacts(
      item: MediaItem(
        id: '1',
        source: source,
        bytes: 100000,
        width: 1080,
        height: 1080,
        addedAt: DateTime(2026, 6, 10),
      ),
      text: text,
      repeat: isCopy ? const RepeatFacts(group: 'g', sameBytes: true) : null,
      safety: SafetyFacts(
        hasCameraDetails: false,
        lookedTwice: true,
        look: look,
        showsPerson: showsPerson,
        seesUnreadWriting: seesUnread,
      ),
    ),
  );

  test('nothing here is ticked but plain sayings', () {
    final ticked = texts.entries
        .where((e) => !e.key.endsWith('quote'))
        .expand((e) => e.value)
        .where((text) => decide(text)?.tickedInAdvance ?? false);
    expect(ticked, isEmpty);
  });

  // Since C38 a plain saying on a card from a chat is ticked. Raise a number
  // when the rules get better, never lower it.
  const tickedQuotes = <String, int>{
    'first quote': _first,
    'second quote': _second,
    'third quote': _third,
    'fresh quote': _fresh,
  };
  for (final MapEntry(key: kind, value: atLeast) in tickedQuotes.entries) {
    test('$kind: plain sayings are ticked', () {
      final ticked = texts[kind]!.where(
        (t) => decide(t)?.tickedInAdvance ?? false,
      );
      // ignore: avoid_print
      print('$kind ticked: ${ticked.length} of ${texts[kind]!.length}');
      expect(ticked.length, greaterThanOrEqualTo(atLeast));
    });
  }

  // Raise a number when the rules get better, never lower it.
  const onItsShelf = <String, int>{
    'first quote': 28,
    'second quote': 27,
    'third quote': 21,
    'fresh quote': 11,
    'first birthday': 5,
    'second birthday': 4,
    'third birthday': 4,
    'fresh birthday': 2,
  };
  for (final MapEntry(key: kind, value: atLeast) in onItsShelf.entries) {
    final shelf = kind.endsWith('quote') ? Shelf.quotes : Shelf.birthdays;
    test('$kind: most are on their shelf', () {
      final right = texts[kind]!.where((t) => decide(t)?.shelf == shelf);
      expect(right.length, greaterThanOrEqualTo(atLeast));
    });
  }

  // Lower a number when the rules get better, never raise it.
  const astray = <String, int>{'second other': 2, 'third other': 1};
  for (final MapEntry(key: kind, value: all) in texts.entries) {
    if (onItsShelf.containsKey(kind)) continue;
    test('$kind: not among the quotes or the birthdays', () {
      final wrong = all.where(
        (t) =>
            <Shelf>[Shelf.quotes, Shelf.birthdays].contains(decide(t)?.shelf),
      );
      expect(
        wrong.length,
        lessThanOrEqualTo(astray[kind] ?? 0),
        reason: wrong.join('\n'),
      );
    });
  }

  const saying = 'The tree that bends survives the storm';

  test('a saying on a photo, a screenshot or with somebody on it is not put '
      'with the quotes', () {
    expect(decide(saying)!.shelf, Shelf.quotes);
    for (final found in <Finding?>[
      decide(saying, look: ImageLook.unknown),
      decide(saying, source: MediaSource.screenshot),
      decide(saying, source: MediaSource.other),
      decide(saying, showsPerson: true),
    ]) {
      expect(found?.shelf, isNot(Shelf.quotes));
    }
  });

  group('a pale card that looks like a page', () {
    test('is on its shelf, but not ticked, also as a copy', () {
      for (final (text, shelf) in <(String, Shelf)>[
        (
          'Good Night Friends\nRest well, tomorrow is a new page',
          Shelf.goodMorning,
        ),
        ('Happy Birthday\nMany happy returns of the day', Shelf.birthdays),
        (saying, Shelf.quotes),
      ]) {
        final found = decide(text, look: _page)!;
        expect(found.shelf, shelf);
        expect(found.tickedInAdvance, isFalse);
        final copy = decide(text, look: _page, isCopy: true)!;
        expect(copy.tickedInAdvance, isFalse);
      }
    });

    test('is a paper when there may be more on it', () {
      for (final text in <String>[
        '',
        'Good Morning\nQuarterly statement for Nayapur residents',
        'Good Morning\nRoom 204 Block 7',
        'Happy Birthday\nAccount closing advance form received',
        'Good Morning\n${List.filled(20, 'happy').join(' ')}',
      ]) {
        expect(decide(text, look: _page)!.shelf, Shelf.protected, reason: text);
      }
      final other = decide('Good Morning', look: _page, seesUnread: true)!;
      expect(other.shelf, Shelf.protected);
      // A page that was photographed has grain.
      const photographed = ImageLook(
        flatShare: 0.4,
        isPlainAndLight: true,
        isPage: true,
      );
      expect(
        decide('Good Morning', look: photographed)!.shelf,
        Shelf.protected,
      );
    });
  });
}

const int _first = 19;
const int _second = 22;
// 20 before C46: "बड़ों का आशीर्वाद सबसे बड़ी पूँजी है" names a blessing, so it
// is held now, as every saying with a word of faith is.
const int _third = 19;
const int _fresh = 10;

const ImageLook _card = ImageLook(flatShare: 0.8);
const ImageLook _page = ImageLook(
  flatShare: 0.8,
  isPlainAndLight: true,
  isPage: true,
);
