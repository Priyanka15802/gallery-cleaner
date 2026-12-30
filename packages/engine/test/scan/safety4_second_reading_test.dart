// C46, finding 4 in docs/input/safety4.md, from
// docs/input/c46_tests/packages_engine_test_scan_safety4_second_reading_test.dart.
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
  ImageReading firstReading(String text) => ImageReading(
    id: '1',
    text: text,
    safety: SafetyFacts(
      hasCameraDetails: false,
      look: const ImageLook(flatShare: 0.8),
    ),
    isFavourite: false,
  );

  Future<AgainWords?> Function() reads(String text) =>
      () async => (text: text, seesUnread: false, hasUnread: false);

  // Finding 4. Before the fix the second reading never gave a tick in the app,
  // because `SecondReading.choose` decided with facts from before the careful
  // look, and `_finding` ticks nothing before it. It now decides as after a
  // look that finds nobody, as the trial (`cards_trial_test.dart`) does.
  test('a second reading that reads the greeting gives its words, as in the '
      'trial', () async {
    final store = await storeWithOneCard();
    final better = await store.afterSecondReading(firstReading(broken), [
      reads(greeting),
    ]);
    expect(better, isNotNull, reason: 'the first reading stands in the app');
  });

  // Finding 3 (the first reading's words are not kept once a second reading
  // gives the tick) waits on Track B: see docs/input/for_track_b.md.
}
