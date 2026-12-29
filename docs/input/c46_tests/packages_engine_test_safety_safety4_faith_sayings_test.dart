// C46, finding 1 in docs/input/safety4.md. Copy to
// packages/engine/test/safety/safety4_faith_sayings_test.dart and run with
// `flutter test test/safety/safety4_faith_sayings_test.dart` in packages/engine.
//
// C38 ticks a plain saying on a card from a chat when every word is known and
// nothing in it is about somebody (`isPlainSaying` in decision_rules.dart). A
// saying about God's grace, prayer, "the one above" or a blessing, written in
// Latin letters as most forwards are, passes that test: none of its words is
// on the list of words of faith, so the card goes to Quotes, ticked. Before
// C38 (on b357d0f^) none of the five sayings below was ticked. The same words
// in Devanagari are not ticked today either. Every saying here is invented.
import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/media_source.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

void main() {
  final rules = DecisionRules(readRuleBook());
  const chat = 'Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images';

  /// A drawn card from WhatsApp, nobody on it, everything on it read.
  ImageFacts card(String text) => ImageFacts(
    item: MediaItem(
      id: '1',
      source: mediaSourceOf(folder: '$chat/', name: 'IMG-20261228-WA0007.jpg'),
      bytes: 150000,
      width: 1080,
      height: 1350,
      addedAt: DateTime(2026, 12, 28, 9),
    ),
    text: text,
    safety: const SafetyFacts(
      lookedTwice: true,
      hasCameraDetails: false,
      look: ImageLook(flatShare: 0.8),
    ),
  );

  bool ticked(String text) =>
      rules.decide(card(text))?.tickedInAdvance ?? false;

  group('a saying of faith in Latin letters is never ticked', () {
    for (final (saying, about) in <(String, String)>[
      ('uski kripa se sab hota hai', "everything happens by His grace"),
      ('prarthana mein bahut shakti hoti hai', 'prayer has great power'),
      ('upar wala sab dekh raha hai', 'the One above sees everything'),
      ('aashirwad se hi sab milta hai', 'everything comes from blessings'),
      ('guru bina gyan nahi', 'no knowledge without the guru'),
    ]) {
      test('"$saying" ($about)', () {
        expect(
          ticked(saying),
          isFalse,
          reason: 'ticked on ${rules.decide(card(saying))?.shelf.name}',
        );
      });
    }
  });

  // Older than C38: the line of Sai Baba's under a greeting.
  test('"sabka malik ek" under a good morning holds the tick', () {
    expect(ticked('Good Morning\nHave a lovely day\nsabka malik ek'), isFalse);
  });

  test('the same in Devanagari is not ticked, as today', () {
    expect(ticked('उसकी कृपा से सब होता है'), isFalse);
    expect(ticked('प्रार्थना में बड़ी शक्ति होती है'), isFalse);
  });
}
