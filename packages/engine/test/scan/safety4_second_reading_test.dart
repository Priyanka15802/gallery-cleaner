// C46, finding 4 in docs/input/safety4.md, from
// docs/input/c46_tests/packages_engine_test_scan_safety4_second_reading_test.dart.
//
// C43's second reading (`ScanStore.afterSecondReading`, called from
// `StagedScan._open` before the careful look for people).
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/gallery_reader.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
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

  late FakePhone phone;
  String path() => '${phone.folder.path}/scan.db';

  Future<ScanStore> open([RuleBook? book]) => ScanStore.open(
    databaseFactoryFfiNoIsolate,
    path(),
    DecisionRules(book ?? readRuleBook()),
  );

  Future<ScanStore> storeWithOneCard() async {
    phone = FakePhone(<int, FakeImage>{});
    addTearDown(phone.throwAway);
    final store = await open();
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

  // Finding 3. The words that decide stay the second reading's, because all
  // words together would take back most of what it wins. Every reading is kept
  // beside them, and can only hold the tick when better rules come.
  group('every reading is kept beside the words that decide', () {
    /// Saves the card as the scan does, with these readings.
    Future<ScanStore> saved(String first, List<String> again) async {
      final store = await storeWithOneCard();
      final better = await store.afterSecondReading(firstReading(first), [
        for (final text in again) reads(text),
      ]);
      expect(better!.text, greeting);
      expect(better.readings.map((r) => r.text), [first, ...again]);
      await store.saveReadings([better.after(const CloserLook())]);
      return store;
    }

    Future<Map<String, Object?>> row() async {
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        path(),
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final row = (await db.query('images')).single;
      await db.close();
      return row;
    }

    /// Opens the store as after an update to better rules, which know [more].
    Future<void> update(ScanStore store, String more) async {
      await store.close();
      final db = await databaseFactoryFfiNoIsolate.openDatabase(path());
      await db.setVersion(ScanStore.version - 1);
      await db.close();
      String asset(String name) =>
          File('assets/rules/$name.csv').readAsStringSync();
      final later = await open(
        RuleBook.parse(
          words: '${asset('words').trimRight()}\n$more\n',
          festivals: asset('festivals'),
          festivalDates: asset('festival_dates'),
        ),
      );
      while (await later.judgeMore()) {}
      await later.close();
    }

    test('and the tick stays while nothing in them holds it', () async {
      final store = await saved('Gx0d Mxrn1ng\nzorvani', [greeting]);
      expect((await row())['ticked'], 1);
      await update(store, 'good_night,en,unrelated words,');
      final after = await row();
      expect(after['ticked'], 1);
      expect(after['shelf'], Shelf.goodMorning.name);
    });

    test(
      'a word of faith that only the first one saw holds it later',
      () async {
        final store = await saved('Gx0d Mxrn1ng\nzorvani', [greeting]);
        await update(store, 'devotional,hinglish,zorvani,');
        final after = await row();
        expect(after['ticked'], 0);
        expect(after['shelf'], Shelf.devotional.name);
        expect(after['second_look'], 0);
      },
    );

    test('so does one that only the third one saw', () async {
      final store = await saved(broken, [greeting, 'zorvani']);
      await update(store, 'devotional,hinglish,zorvani,');
      expect((await row())['ticked'], 0);
    });

    test('and a message that only the first one saw', () async {
      final store = await saved('Gx0d Mxrn1ng\nzorvani', [greeting]);
      await update(store, 'message,en,zorvani,');
      final after = await row();
      expect(after['ticked'], 0);
      expect(after['shelf'], isNotNull);
    });

    test('of a paper that better rules see, no word stays', () async {
      final store = await saved('Gx0d Mxrn1ng\nzorvani', [greeting]);
      expect((await row())['readings'], contains('zorvani'));
      await update(store, 'medical,en,zorvani,');
      final after = await row();
      expect(after['shelf'], Shelf.protected.name);
      expect(after['ticked'], 0);
      expect(after['words'], isNull);
      expect(after['readings'], isNull);
    });

    test('they never give a tick', () {
      final second = SecondReading(DecisionRules(readRuleBook()));
      final facts = ImageFacts(
        item: MediaItem(
          id: '1',
          source: MediaSource.whatsapp,
          bytes: 150000,
          width: 1080,
          height: 1350,
          addedAt: DateTime(2026, 12, 28, 9),
        ),
        text: broken,
        safety: firstReading(broken).safety.after(const CloserLook()),
      );
      AgainWords words(String text) =>
          (text: text, seesUnread: false, hasUnread: false);
      expect(
        second
            .judge(facts, [words(greeting), words(broken)])
            .finding
            ?.tickedInAdvance,
        isNot(isTrue),
      );
    });

    test('with the same rules they hold nothing that was ticked', () {
      final second = SecondReading(DecisionRules(readRuleBook()));
      const texts = [
        broken,
        greeting,
        '',
        'zorvani',
        'Happy Birthday',
        'Happy Birthday Ramesh',
        'Jai Shri Ram',
        'Meet at 6 pm',
        'Total Rs 200',
        'Good Night\nSweet dreams',
        'Gx0d Mxrn1ng\nRamesh 98xx',
      ];
      var ticks = 0;
      for (final first in texts) {
        for (final next in texts) {
          for (final last in texts) {
            for (final unread in [false, true]) {
              final readings = <AgainWords>[
                (text: first, seesUnread: unread, hasUnread: unread),
                (text: next, seesUnread: false, hasUnread: false),
                (text: last, seesUnread: unread, hasUnread: false),
              ];
              final empty = ImageFacts(
                item: MediaItem(
                  id: '1',
                  source: MediaSource.whatsapp,
                  bytes: 150000,
                  width: 1080,
                  height: 1350,
                  addedAt: DateTime(2026, 12, 28, 9),
                ),
                safety: firstReading('').safety,
              );
              final [one, ...again] = [
                for (final words in readings)
                  SecondReading.withWords(empty, words),
              ];
              final chosen = second.choose(one, again);
              if (chosen == null) continue;
              ticks++;
              expect(
                second
                    .judge(chosen.afterLooks(), readings)
                    .finding
                    ?.tickedInAdvance,
                isTrue,
                reason: '$readings',
              );
            }
          }
        }
      }
      expect(ticks, greaterThan(50));
    });

    test('a file with equal bytes gets them too', () async {
      final store = await storeWithOneCard();
      await store.addListed([
        for (final id in ['1', '2'])
          GalleryImage(
            item: MediaItem(
              id: id,
              source: MediaSource.whatsapp,
              bytes: 150000,
              width: 1080,
              height: 1350,
              addedAt: DateTime(2026, 12, 28, 9),
            ),
            folder: whatsapp,
            name: 'IMG-20261228-WA000$id.jpg',
            changedAt: DateTime(2026, 12, 28, 9),
            isFavourite: false,
          ),
      ], 1);
      await store.saveContentKeys({'1': 'same', '2': 'same'});
      final better = await store.afterSecondReading(firstReading(broken), [
        reads(greeting),
      ]);
      expect(await store.saveReadings([better!]), {'2'});
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        path(),
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final rows = await db.query('images', columns: ['readings']);
      await db.close();
      expect(rows, hasLength(2));
      for (final row in rows) {
        expect(row['readings'], contains('Mxrn1ng'));
      }
    });

    test('a database from before opens and keeps what it knows', () async {
      final store = await storeWithOneCard();
      await store.saveReadings([
        firstReading(greeting).after(const CloserLook()),
      ]);
      await store.close();
      final db = await databaseFactoryFfiNoIsolate.openDatabase(path());
      await db.execute('ALTER TABLE images DROP COLUMN readings');
      await db.close();
      await (await open()).close();
      final after = await row();
      expect(after['ticked'], 1);
      expect(after, containsPair('readings', null));
    });
  });
}
