// C46, findings 3 and 4 in docs/input/safety4.md. Copy to
// packages/engine/test/scan/safety4_second_reading_test.dart and run with
// `flutter test test/scan/safety4_second_reading_test.dart` in packages/engine.
//
// C43's second reading (`ScanStore.afterSecondReading`, called from
// `StagedScan._open` before the careful look for people).
import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/gallery_reader.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/scan/scan_store.dart';
import 'package:engine/src/scan/second_reading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_phone.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  const broken = 'Gx0d Mxrn1ng\nHxve a lxv';
  const greeting = 'Good Morning\nHave a lovely day';

  Future<ScanStore> storeWithOneCard() async {
    final phone = FakePhone(<int, FakeImage>{});
    addTearDown(phone.throwAway);
    final store = await ScanStore.open(
      databaseFactoryFfiNoIsolate,
      '${phone.folder.path}/scan.db',
      DecisionRules(readRuleBook()),
    );
    addTearDown(store.close);
    await store.addListed(<GalleryImage>[
      GalleryImage(
        item: MediaItem(
          id: '1',
          source: MediaSource.whatsapp,
          bytes: 150000,
          width: 1080,
          height: 1350,
          addedAt: DateTime(2026, 12, 28, 9),
        ),
        folder: whatsapp,
        name: 'IMG-20261228-WA0007.jpg',
        changedAt: DateTime(2026, 12, 28, 9),
        isFavourite: false,
      ),
    ], 1);
    return store;
  }

  /// A drawn card from WhatsApp with nobody on it, as `StagedScan._open` has
  /// it when it asks for the second reading: the careful look for people comes
  /// only after it, so [SafetyFacts.lookedTwice] is still false there.
  ImageReading firstReading(String text, {bool lookedTwice = false}) =>
      ImageReading(
        id: '1',
        text: text,
        safety: SafetyFacts(
          hasCameraDetails: false,
          look: const ImageLook(flatShare: 0.8),
          lookedTwice: lookedTwice,
        ),
        isFavourite: false,
      );

  Future<AgainWords?> Function() reads(String text) =>
      () async => (text: text, seesUnread: false, hasUnread: false);

  // Finding 4. Not about safety: in the app the second reading never gives a
  // tick, because `SecondReading.choose` decides with facts from before the
  // careful look, and `_finding` ticks nothing before it. The trial
  // (`cards_trial_test.dart`) decides with `lookedTwice: true`, so the counts
  // in cards_result.md are not what the app does.
  test('a second reading that reads the greeting gives its words, as in the '
      'trial', () async {
    final store = await storeWithOneCard();
    final better = await store.afterSecondReading(firstReading(broken), [
      reads(greeting),
    ]);
    expect(better, isNotNull, reason: 'the first reading stands in the app');
  });

  // Finding 3. Once a second reading gives the tick, only its own words are
  // saved. What the first reading read is gone, also for every later judging
  // of the saved words (`_judgeWordsAgain` after an update of the rules).
  test('the words of the first reading are kept beside the second', () async {
    final store = await storeWithOneCard();
    const first = 'Gx0d Mxrn1ng\nRamesh 98xx';
    final better = await store.afterSecondReading(
      // As the trial has it, so that the second reading gives its tick today.
      firstReading(first, lookedTwice: true),
      [reads(greeting)],
    );
    expect(better, isNotNull);
    expect(better!.text, contains('Ramesh'));
  });
}
