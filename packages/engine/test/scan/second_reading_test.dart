import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/media_source.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/scan/second_readers.dart';
import 'package:engine/src/scan/second_reading.dart';
import 'package:engine/src/scan/second_reading_messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

/// C43: when a second reading is asked for, and what it may change. Every
/// card here is invented.
void main() {
  final rules = DecisionRules(readRuleBook());
  final second = SecondReading(rules);

  const chat = 'Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images';
  const greeting = 'Good Morning\nHave a lovely day';

  ImageFacts facts(
    String text, {
    String folder = chat,
    String name = 'IMG-20261228-WA0007.jpg',
    bool camera = false,
    bool people = false,
    bool sees = false,
    double flat = 0.8,
  }) => ImageFacts(
    item: MediaItem(
      id: '1',
      source: mediaSourceOf(folder: '$folder/', name: name),
      bytes: 150000,
      width: 1080,
      height: 1350,
      addedAt: DateTime(2026, 12, 28, 9),
    ),
    text: text,
    // As the scan has it when it asks for the second reading: the careful look
    // for people comes after (C46, finding 4).
    safety: SafetyFacts(
      hasCameraDetails: camera,
      look: ImageLook(flatShare: flat),
      showsPerson: people,
      seesUnreadWriting: sees,
    ),
  );

  ImageFacts again(String text, {bool sees = false}) => SecondReading.withWords(
    facts('', sees: sees),
    (text: text, seesUnread: sees, hasUnread: false),
  );

  test('the greeting read well is ticked by itself', () {
    final card = facts(greeting);
    expect(rules.decide(card)?.tickedInAdvance, isNot(isTrue));
    expect(rules.decide(card.afterLooks())?.tickedInAdvance, isTrue);
  });

  group('asked for', () {
    test('a card from a chat whose first reading came out broken', () {
      expect(second.isWanted(facts('Gx0d Mxrn1ng\nHxve a lxv')), isTrue);
    });

    test('a card from a chat with writing that could not be read', () {
      expect(second.isWanted(facts('', sees: true)), isTrue);
    });

    test('not when the first reading already ticks it', () {
      expect(second.isWanted(facts(greeting)), isFalse);
    });

    test('not when the first reading found a word of faith', () {
      expect(second.isWanted(facts('Jai Shri Ram\nGx0d Mxrn1ng')), isFalse);
    });

    test('not for a photo from a camera', () {
      expect(
        second.isWanted(facts('Gx0d Mxrn1ng', folder: 'DCIM/Camera', camera: true)),
        isFalse,
      );
    });

    test('not for an image that did not come through a chat', () {
      expect(
        second.isWanted(
          facts('Gx0d Mxrn1ng', folder: 'Download', name: 'card_2812.jpg'),
        ),
        isFalse,
      );
    });

    test('not when somebody is on it', () {
      expect(second.isWanted(facts('Gx0d Mxrn1ng', people: true)), isFalse);
    });

    test('not for a picture that does not look drawn', () {
      expect(second.isWanted(facts('Gx0d Mxrn1ng', flat: 0.3)), isFalse);
    });

    test('not when nothing was written on it', () {
      expect(second.isWanted(facts('')), isFalse);
    });
  });

  group('what the second reading may change', () {
    final first = facts('Gx0d Mxrn1ng\nHxve a lxv');

    test('its greeting gives the tick', () {
      final chosen = second.choose(first, [again('Gx0d'), again(greeting)]);
      expect(chosen?.text, greeting);
    });

    test('nothing, when it reads no better', () {
      expect(second.choose(first, [again('Gx0d Mxrn1ng')]), isNull);
    });

    test('it keeps what it could not read, so that the rules see it', () {
      final read = again(greeting, sees: true);
      expect(read.safety?.seesUnreadWriting, isTrue);
    });

    // C44: on Android writing it could not read holds no tick by itself. A
    // Gujarati "જય માતાજી" beside "સુપ્રભાત" came out as broken letters and
    // "सुप्रभात" in the second reading, and was ticked.
    test('nothing, when it saw writing it could not read', () {
      final read = again(greeting, sees: true);
      expect(rules.decide(read.afterLooks())?.tickedInAdvance, isTrue);
      expect(second.choose(first, [again(greeting, sees: true)]), isNull);
      expect(
        second.choose(first, [again(greeting, sees: true), again(greeting)])?.text,
        greeting,
      );
    });

    test('a word of faith in the other reading holds the tick', () {
      expect(
        second.choose(first, [again(greeting), again('Jai Mata Di')]),
        isNull,
      );
    });

    test('a word of faith in the first reading holds it too', () {
      final faith = facts('Jai Mata Di\nGx0d Mxrn1ng', sees: true);
      expect(second.choose(faith, [again(greeting)]), isNull);
    });

    test('a message for one person holds it', () {
      expect(
        second.choose(first, [
          again('Good Morning Papa\nI reached Pune at 6, please call me'),
        ]),
        isNull,
      );
    });

    test('a bill holds it', () {
      expect(
        second.choose(first, [
          again(greeting),
          again('Invoice No 4471\nTotal amount Rs 1,250\nGST 18%'),
        ]),
        isNull,
      );
    });
  });

  test('Android reads in the two ways and counts them as the first', () async {
    final api = _Api({
      ReadingWay.inverted: [_line('Good Morning', 0.9), _line('Have a lovely day', 0.9)],
      ReadingWay.brightest: [_line('शुभ प्रभात', 0.95)],
    });
    final reads = PhoneReadsAgain(api).readingsOf('42');
    final words = [for (final read in reads) await read()];
    expect(api.asked, [
      ('content://media/external/images/media/42', ReadingWay.inverted),
      ('content://media/external/images/media/42', ReadingWay.brightest),
    ]);
    expect(words[0]?.text, greeting);
    expect(words[0]?.seesUnread, isFalse);
    expect(words[1]?.text, 'शुभ प्रभात');
  });

  test('Android: a line read unsurely counts as writing it could not read', () async {
    final api = _Api({
      ReadingWay.inverted: [_line('Xqvz Wplk', 0.2)],
    });
    final words = await PhoneReadsAgain(api).readingsOf('7').first();
    expect(words?.seesUnread, isTrue);
  });

  test('iPhone puts the lines together as in the first reading', () async {
    final api = _Api({
      ReadingWay.inverted: [_line('सुप्रभात', 0.95)],
    }, iphone: true);
    final reads = IphoneReadsAgain(api).readingsOf('A1/L0/001');
    final words = [for (final read in reads) await read()];
    expect(api.asked.map((asked) => asked.$1), everyElement('A1/L0/001'));
    expect(words[0]?.text, 'सुप्रभात');
    // The second way found nothing on this phone.
    expect(words[1], isNull);
  });
}

AgainLine _line(String text, double confidence) => AgainLine(
  text: text,
  confidence: confidence,
  left: 0.1,
  top: 0.1,
  right: 0.9,
  bottom: 0.2,
);

final class _Api extends SecondReadingApi {
  _Api(this.answers, {this.iphone = false});

  final Map<ReadingWay, List<AgainLine>> answers;

  /// Gives the lines as our Hindi reader's, as on an iPhone.
  final bool iphone;
  final List<(String, ReadingWay)> asked = [];

  @override
  Future<AgainReading?> readAgain(String id, ReadingWay way) async {
    asked.add((id, way));
    final lines = answers[way];
    return lines == null
        ? null
        : AgainReading(
            lines: iphone ? const [] : lines,
            hindiLines: iphone ? lines : const [],
            areas: const [],
            width: 1080,
            height: 1350,
          );
  }
}
