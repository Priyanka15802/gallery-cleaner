import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/memories/own_photo_finder.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

final DateTime today = DateTime(2026, 12, 27, 19);
final FaceBox face = FaceBox(left: 0.4, top: 0.4, right: 0.6, bottom: 0.6);

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  FakeImage photo({
    DateTime? taken,
    String folder = 'DCIM/Camera/',
    String? name,
    String? words = '',
    String? camera = 'Testphone',
    bool hasPeople = false,
    bool isPage = false,
  }) {
    final at = taken ?? DateTime(2025, 12, 26, 10);
    return FakeImage(
      folder: folder,
      name: name,
      words: words,
      camera: camera,
      isPage: isPage,
      faces: [if (hasPeople) face],
      addedAt: at,
      changedAt: at.millisecondsSinceEpoch ~/ 1000,
    );
  }

  Future<RealEngine> searched(FakePhone phone) async {
    final engine = phone.engine();
    expect((await engine.scan().last).stage, ScanStage.done);
    phone.opened.clear();
    phone.read.clear();
    return engine;
  }

  Future<String?> ask(
    RealEngine engine, {
    Set<String> without = const {},
  }) async => (await engine.ownPhoto(today, without: without))?.id;

  test('one with people comes first, and it says when it was taken', () async {
    final phone = phoneWith({
      1: photo(),
      2: photo(taken: DateTime(2024, 12, 28, 9), hasPeople: true),
      3: photo(),
    });
    final engine = await searched(phone);
    final found = await engine.ownPhoto(today);
    expect(found?.id, '2');
    expect(found?.addedAt, DateTime(2024, 12, 28));
    // Without that one there is still another.
    expect(await ask(engine, without: {'2'}), isIn(['1', '3']));
    expect(await ask(engine, without: {'1', '2', '3'}), isNull);
  });

  test(
    'the search opens none of them, and asking opens twelve at most',
    () async {
      final phone = phoneWith({
        for (var id = 1; id <= 40; id++)
          id: photo(taken: DateTime(2025, 12, 26, 10, id)),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      expect(phone.opened, isEmpty);
      expect(await ask(engine), isNotNull);
      expect(phone.opened, hasLength(OwnPhotoFinder.most));
      // Only the words of the one that is shown.
      expect(phone.read, hasLength(1));
      // The careful look is for ticks.
      expect(phone.closer, isEmpty);
    },
  );

  test(
    'nothing from another week, a chat, a screenshot or another app',
    () async {
      final phone = phoneWith({
        1: photo(taken: DateTime(2025, 12, 20), hasPeople: true),
        2: photo(taken: DateTime(2026, 12, 26), hasPeople: true),
        3: photo(folder: whatsapp, hasPeople: true),
        4: photo(name: 'IMG-20251226-WA0001.jpg', hasPeople: true),
        5: photo(folder: 'Pictures/Screenshots/', hasPeople: true),
        6: photo(name: 'Screenshot_20251226-101112.jpg', hasPeople: true),
        7: photo(folder: 'Download/', hasPeople: true),
        8: photo(folder: 'DCIM/Snapchat/', hasPeople: true),
        // In the camera's folder, but no camera has written in it.
        9: photo(camera: null, hasPeople: true),
      });
      final engine = await searched(phone);
      expect(await ask(engine), isNull);
      expect(phone.opened, [9]);
    },
  );

  test('never a paper, also when a face is on it', () async {
    final engine = await searched(
      phoneWith({
        1: photo(
          hasPeople: true,
          words: 'Government of India\nPriya\n1234 5678 9012',
        ),
        2: photo(isPage: true, hasPeople: true),
        3: photo(words: 'Tax invoice\nTotal Rs 450'),
      }),
    );
    expect(await ask(engine), isNull);
  });

  test('no paper in a script that the phone does not know', () async {
    final engine = await searched(
      phoneWith({
        1: photo(hasPeople: true)..hasStrangeWriting = true,
        2: photo()..hasStrangeWriting = true,
        3: photo(taken: DateTime(2023, 12, 26)),
      }),
    );
    expect(await ask(engine), '3');
    expect(await ask(engine, without: {'3'}), isNull);
  });

  test('after a move to a new phone the name says the day', () async {
    final moved = DateTime(2026, 11, 3, 12);
    final engine = await searched(
      phoneWith({
        1: photo(taken: moved, name: 'IMG_20231225_101112.jpg'),
        // Nobody knows when.
        for (var id = 2; id <= 30; id++) id: photo(),
      }),
    );
    final found = await engine.ownPhoto(today);
    expect(found?.id, '1');
    expect(found?.addedAt, DateTime(2023, 12, 25));
    expect(await ask(engine, without: {'1'}), isNull);
  });

  test('nothing that is in the bin or has left the phone', () async {
    final phone = phoneWith({1: photo(), 2: photo(), 3: photo()});
    final engine = await searched(phone);
    await engine.moveToBin(['1']);
    // The person did this in another app, after the search.
    phone.bin.inside.add(2);
    phone.images.remove(3);
    expect(await ask(engine), isNull);
    expect(phone.opened, isEmpty);
  });

  test('it answers while the phone asks about a move', () async {
    final phone = phoneWith({1: photo(), 2: FakeImage(words: 'Good morning')});
    final engine = await searched(phone);
    String? found;
    phone.bin.whileAsking = () async => found = await ask(engine);
    await engine.moveToBin(['2']);
    expect(found, '1');
  });

  test('a slow phone shows what is ready', () async {
    final phone = phoneWith({for (var id = 1; id <= 9; id++) id: photo()})
      ..ownPhotoWithin = const Duration(milliseconds: 500);
    final engine = await searched(phone);
    phone.beforeOpening = (id) =>
        phone.opened.length > 1 ? Completer<void>().future : Future.value();
    expect(await ask(engine), isNotNull);
  });

  test('a face whose words take too long gives way to what is ready', () async {
    final phone = phoneWith({
      1: photo(taken: DateTime(2024, 12, 26)),
      2: photo(hasPeople: true),
    })..ownPhotoWithin = const Duration(milliseconds: 500);
    final engine = await searched(phone);
    phone.beforeReading = (id) =>
        id == 2 ? Completer<void>().future : Future.value();
    expect(await ask(engine), '1');
  });

  test('a phone that does not answer gives none in the end', () async {
    final phone = phoneWith({1: photo(), 2: photo()})
      ..ownPhotoWithin = const Duration(milliseconds: 500);
    final engine = await searched(phone);
    phone.beforeOpening = (_) => Completer<void>().future;
    expect(await ask(engine), isNull);
  });

  test('it opens one at a time, and rests as long as each took', () async {
    final phone = phoneWith({for (var id = 1; id <= 5; id++) id: photo()});
    final engine = await searched(phone);
    const took = Duration(milliseconds: 40);
    final clock = Stopwatch()..start();
    final starts = <Duration>[];
    phone.beforeOpening = (_) {
      starts.add(clock.elapsed);
      return Future<void>.delayed(took);
    };
    expect(await ask(engine), isNotNull);
    expect(starts, hasLength(5));
    for (var i = 1; i < starts.length; i++) {
      expect(starts[i] - starts[i - 1], greaterThanOrEqualTo(took * 1.9));
    }
  });

  group('a move to the bin ends it at once,', () {
    // Long enough to fail the test if nothing ended it.
    const long = Duration(minutes: 5);

    test('with what is ready', () async {
      final phone = phoneWith({
        for (var id = 1; id <= 9; id++) id: photo(),
        10: FakeImage(words: 'Good morning'),
      })..ownPhotoWithin = long;
      final engine = await searched(phone);
      final second = Completer<void>();
      phone.beforeOpening = (_) {
        if (phone.opened.length < 2) return Future.value();
        second.complete();
        return Completer<void>().future;
      };
      final found = ask(engine);
      await second.future;
      expect((await engine.moveToBin(['10'])).changedIds, ['10']);
      expect(await found, isNotNull);
      expect(phone.opened, hasLength(2));
    });

    test('and no other photo is opened', () async {
      final phone = phoneWith({
        for (var id = 1; id <= 9; id++) id: photo(),
        10: FakeImage(words: 'Good morning'),
      })..ownPhotoWithin = long;
      final engine = await searched(phone);
      final opening = Completer<void>();
      final first = Completer<void>();
      phone.beforeOpening = (_) {
        if (!first.isCompleted) first.complete();
        return opening.future;
      };
      final found = ask(engine);
      await first.future;
      await engine.moveToBin(['10']);
      expect(await found, isNull);
      opening.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(phone.opened, hasLength(1));
      expect(phone.read, isEmpty);
    });
  });

  test('a second question ends the first one', () async {
    final phone = phoneWith({1: photo(), 2: photo()})
      ..ownPhotoWithin = const Duration(minutes: 5);
    final engine = await searched(phone);
    final first = Completer<void>();
    phone.beforeOpening = (_) {
      if (first.isCompleted) return Future.value();
      first.complete();
      return Completer<void>().future;
    };
    final early = ask(engine);
    await first.future;
    expect(await ask(engine), isNotNull);
    expect(await early, isNull);
  });

  test('before the first search there is none, and nothing is saved', () async {
    final phone = phoneWith({1: photo(hasPeople: true)});
    final engine = phone.engine();
    expect(await ask(engine), isNull);
    await engine.scan().drain<void>();
    Future<List<Map<String, Object?>>> saved() async {
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final rows = await db.query('images');
      await db.close();
      return rows;
    }

    final before = await saved();
    expect(await ask(engine), '1');
    expect(await saved(), before);
  });
}
