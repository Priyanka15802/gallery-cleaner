// C36, finding 3 in docs/input/review_engine_code.md. Copy to
// packages/engine/test/scan/c36_many_values_test.dart and run with
// `flutter test test/scan/c36_many_values_test.dart` in packages/engine.
//
// Android 11 has SQLite 3.28, which takes at most 999 values in one question
// (SQLITE_MAX_VARIABLE_NUMBER). `ScanStore._parts` keeps to 200 for that
// reason, but `_learnFromKept` gets every image that equals the ones just
// opened, in one question. With about a thousand files of the same bytes, the
// save fails there, and so does every later search at the same image. The
// computer's SQLite takes 32,766, so this test counts the values instead,
// with the logger of sqflite_common, which comes with sqflite_common_ffi.
// ignore_for_file: depend_on_referenced_packages, experimental_member_use
import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/gallery_reader.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/scan/scan_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqflite_logger.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import '../scan/fake_phone.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('no question asks SQLite for more than 999 values', () async {
    var most = 0;
    final factory = SqfliteDatabaseFactoryLogger(
      databaseFactoryFfiNoIsolate,
      options: SqfliteLoggerOptions(
        type: SqfliteDatabaseFactoryLoggerType.all,
        log: (event) {
          if (event is SqfliteLoggerSqlEvent) {
            final values = event.arguments;
            if (values is List && values.length > most) most = values.length;
          }
        },
      ),
    );
    final phone = FakePhone(<int, FakeImage>{});
    addTearDown(phone.throwAway);
    final store = await ScanStore.open(
      factory,
      '${phone.folder.path}/scan.db',
      DecisionRules(readRuleBook()),
    );
    addTearDown(store.close);

    // The same good-morning card, saved 1,200 times from the groups.
    const copies = 1200;
    await store.addListed(<GalleryImage>[
      for (var id = 1; id <= copies; id++)
        GalleryImage(
          item: MediaItem(
            id: '$id',
            source: MediaSource.whatsapp,
            bytes: 54321,
            width: 1000,
            height: 1000,
            addedAt: DateTime(2026, 12, 20, 8),
          ),
          folder: whatsapp,
          name: 'IMG-20261220-WA${'$id'.padLeft(4, '0')}.jpg',
          changedAt: DateTime(2026, 12, 20, 8),
          isFavourite: false,
        ),
    ], await store.nextListing());
    await store.saveContentKeys(<String, String>{
      for (var id = 1; id <= copies; id++) '$id': 'same bytes',
    });
    most = 0;

    // The first of them is opened and read.
    await store.saveReadings(<ImageReading>[
      const ImageReading(
        id: '1',
        text: 'Good Morning\nHave a nice day',
        safety: SafetyFacts(look: ImageLook(flatShare: 0.6)),
        isFavourite: false,
      ),
    ]);

    expect(
      most,
      lessThanOrEqualTo(999),
      reason:
          'Android 11 refuses such a question with "too many SQL variables"',
    );
  });
}
