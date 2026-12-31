import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';
import '../videos/fake_stills.dart';

/// B81, the fifth look at safety, parts 3 and 4: what one tap on "Tick all" may
/// take. The app leaves out what was brought back on its own Bin screen. What
/// was brought back in the phone's gallery, on an iPhone the only way, only the
/// engine knows.
void main() {
  setUpAll(sqfliteFfiInit);

  const yoga = 'Yoga classes\nFor all ages\nJoin today';
  const sale = 'Mega sale\nFlat 50% off\nShop now\nCall 90000 12345';
  final may = DateTime(2026, 5, 2);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Set<String> idsOf(List<Finding> found) => {for (final f in found) f.item.id};

  /// Moves [id] to the bin, and brings it back in another app.
  Future<void> bringBackElsewhere(
    FakePhone phone,
    EngineApi engine,
    int id,
  ) async {
    expect((await engine.moveToBin(['$id'])).changedIds, ['$id']);
    phone.bin.inside.remove(id);
    await engine.scan().drain<void>();
  }

  /// Those that one tap on a year takes: the ones without a guard.
  Set<String> inOneTap(List<Finding> found) =>
      idsOf([...found.where((f) => f.guards.isEmpty)]);

  group('one that the person brought back in another app is not taken by one '
      'tap among', () {
    test('the posters', () async {
      final phone = phoneWith({
        1: FakeImage(words: yoga, bytes: 1, addedAt: may),
        2: FakeImage(words: sale, bytes: 2, addedAt: may),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      expect(idsOf(await engine.posters()), {'1', '2'});
      expect(inOneTap(await engine.posters()), {'1', '2'});
      await bringBackElsewhere(phone, engine, 1);
      expect(inOneTap(await engine.posters()), {'2'});
      expect(idsOf(await engine.posters()), {'1', '2'});
    });

    test('the old screenshots', () async {
      FakeImage shot(int bytes) => FakeImage(
        words: 'Settings\nBluetooth\nDisplay and brightness',
        folder: 'Pictures/Screenshots/',
        bytes: bytes,
        addedAt: may,
      );
      final phone = phoneWith({1: shot(1), 2: shot(2)});
      final engine = phone.engine();
      await engine.scan().drain<void>();
      expect(idsOf(await engine.screenshots()), {'1', '2'});
      expect(inOneTap(await engine.screenshots()), {'1', '2'});
      await bringBackElsewhere(phone, engine, 1);
      expect(inOneTap(await engine.screenshots()), {'2'});
      expect(idsOf(await engine.screenshots()), {'1', '2'});
    });

    test('those on Take a look that one tap ticks', () async {
      FakeImage card(int id) => FakeImage(
        words:
            'Good Morning\nZorblat quintexa fremwick ploverdane grubnash '
            'vermilop $id',
        bytes: id,
      );
      final phone = phoneWith({1: card(1), 2: card(2)});
      final engine = phone.engine();
      await engine.scan().drain<void>();
      expect((await engine.lookCarefully().last).passed, {'1', '2'});
      await bringBackElsewhere(phone, engine, 1);
      expect((await engine.lookCarefully().last).passed, {'2'});
      expect(idsOf(await engine.findings(Shelf.notSure)), {'1', '2'});
    });

    test('the videos that look like greetings', () async {
      FakeImage video(int bytes) =>
          FakeImage(isVideo: true, bytes: bytes, addedAt: may);
      const wish = [Scene('Good Morning\nHave a nice day')];
      final phone = phoneWith({1: video(5000), 2: video(6000)})
        ..stills = FakeStills({1: wish, 2: wish});
      final engine = phone.engine();
      await engine.scanVideos().drain<void>();
      Future<Set<String>> greetings() async => {
        for (final f in await engine.videos())
          if (f.reasons.contains(Reason.greetingText)) f.item.id,
      };
      expect(await greetings(), {'1', '2'});
      expect((await engine.moveToBin(['1'])).changedIds, ['1']);
      phone.bin.inside.remove(1);
      await engine.scanVideos().drain<void>();
      expect(await greetings(), {'2'});
      expect(idsOf(await engine.videos()), {'1', '2'});
    });
  });

  test('a poster with a person on it says so, and one without does not, so '
      'that one tap on a year can leave it out', () async {
    final phone = phoneWith({
      1: FakeImage(words: sale, bytes: 1, addedAt: may)
        ..closer = const CloserLook(showsPerson: true),
      2: FakeImage(words: sale, bytes: 2, addedAt: may),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final guards = {
      for (final f in await engine.posters()) f.item.id: f.guards,
    };
    expect(guards, {
      '1': [Guard.faceInPhoto],
      '2': isEmpty,
    });
  });

  test('news with a person on it says so too', () async {
    const tips =
        'Health Tips\nDrink warm water every morning\nWalk for 30 minutes a '
        'day\nEat more fruits and vegetables\nAvoid sugar\nShare this with '
        'everyone\nForward to all groups';
    final phone = phoneWith({
      1: FakeImage(words: tips, bytes: 1, addedAt: may)
        ..closer = const CloserLook(showsPerson: true),
      2: FakeImage(words: tips, bytes: 2, addedAt: may),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final guards = {for (final f in await engine.news()) f.item.id: f.guards};
    expect(guards, {
      '1': [Guard.faceInPhoto],
      '2': isEmpty,
    });
  });

  test('after an update no poster is offered before it was judged again, also '
      'while a search runs', () async {
    final phone = phoneWith({
      // More than are judged at once.
      for (var id = 1; id <= 120; id++)
        id: FakeImage(words: yoga, bytes: id, addedAt: may),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    expect(await engine.posters(limit: 1000), hasLength(120));
    await engine.finishSearch();
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    // As version 18 left them, before the rules knew that they say more.
    await db.execute(
      "UPDATE images SET words = 'Jai Shri Ram\nBhajan sandhya' "
      'WHERE bytes <= 60',
    );
    await db.execute('PRAGMA user_version = 18');
    await db.execute('DROP INDEX news');
    await db.execute('ALTER TABLE images DROP COLUMN news_from');
    await db.close();

    final updated = phone.engine();
    var wrong = 0;
    await for (final _ in updated.scan()) {
      wrong += (await updated.posters(limit: 1000))
          .where((f) => f.item.bytes <= 60)
          .length;
    }
    expect(wrong, 0);
    expect(await updated.posters(limit: 1000), hasLength(60));
  });

  test('a poster is somewhere to be seen again when the phone had a wrong date '
      'for a while', () async {
    final phone = phoneWith({
      1: FakeImage(words: yoga, addedAt: DateTime(2026, 12, 22)),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final before = await engine.findings(Shelf.notSure);
    expect(await engine.posters(), isEmpty);
    await engine.finishSearch();

    final today = phone.today;
    phone.today = DateTime(2030);
    final ahead = phone.engine();
    expect(idsOf(await ahead.posters()), {'1'});
    await ahead.finishSearch();

    phone.today = today;
    final right = phone.engine();
    expect(await right.posters(), isEmpty);
    expect(idsOf(await right.findings(Shelf.notSure)), idsOf(before));
    expect(before, isNotEmpty);
  });
}
