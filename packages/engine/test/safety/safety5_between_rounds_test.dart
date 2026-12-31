// The fifth look at safety (C52 part 2, B81): what the phone's own gallery app
// does to an image while its shelf is open here, between two rounds of eleven.

import 'package:contracts/contracts.dart';
import 'package:engine/src/bin/bin_messages.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

/// What the app does before each round, when it reads the whole shelf again.
const int everything = 1 << 30;

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<List<Finding>> all(EngineApi engine) async => <Finding>[
    for (final shelf in Shelf.values)
      ...await engine.findings(shelf, limit: everything),
  ];

  /// Three copies of one picture that is on no other shelf.
  FakePhone threeCopies() => phoneWith({
    for (var id = 1; id <= 3; id++)
      id: FakeImage(words: 'Sunset at the lake', content: 'lake'),
  });

  Future<String> bestOf(EngineApi engine) async =>
      (await engine.findings(Shelf.copies))
          .singleWhere((f) => f.isBestCopy)
          .item
          .id;

  for (final how in <String>['deleted', 'moved to the bin', 'edited']) {
    test('no copy stays ticked once the copy that stays was $how in another '
        'app', () async {
      final phone = threeCopies();
      final engine = phone.engine();
      await engine.scan().drain<void>();
      final best = await bestOf(engine);
      expect((await all(engine)).where((f) => f.tickedInAdvance), hasLength(2));

      final id = int.parse(best);
      switch (how) {
        case 'deleted':
          phone.images.remove(id);
        case 'edited':
          phone.images[id] = FakeImage(bytes: 700, changedAt: 9);
        case _:
          phone.bin.inside.add(id);
      }

      final now = await all(engine);
      expect(now.map((f) => f.item.id), isNot(contains(best)));
      expect(now.where((f) => f.tickedInAdvance), isEmpty);
      // The next search finds the copies that are left again.
      await engine.scan().drain<void>();
      expect((await all(engine)).where((f) => f.tickedInAdvance), hasLength(1));
    });
  }

  test('an image that was deleted in another app is no longer ticked, so that '
      'it does not hold up the next round', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 5; id++)
        id: FakeImage(words: 'Good Morning\nHave a nice day', bytes: 1000 + id),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    phone.images.remove(4);
    expect((await all(engine)).map((f) => f.item.id).toSet(), {
      '1',
      '2',
      '3',
      '5',
    });
  });

  test(
    'an image that became a favourite in another app is no longer ticked',
    () async {
      final phone = phoneWith({
        for (var id = 1; id <= 5; id++)
          id: FakeImage(
            words: 'Good Morning\nHave a nice day',
            bytes: 1000 + id,
          ),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      phone.images[4]!.isFavourite = true;
      final now = await all(engine);
      expect(now, hasLength(5));
      expect(now.where((f) => !f.tickedInAdvance).map((f) => f.item.id), ['4']);
    },
  );

  test('a late yes: the copy that stays went after a no, and its copies lose '
      'their ticks', () async {
    final phone = threeCopies();
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final best = await bestOf(engine);
    phone.bin.answers.add(BinAnswer.no);
    await engine.moveToBin([best]);
    phone.bin.inside.add(int.parse(best));
    expect((await all(engine)).where((f) => f.tickedInAdvance), isEmpty);
    expect((await engine.binState()).count, 1);
  });

  for (final how in <String>['deleted', 'edited']) {
    test(
      'the same when the copy that stays was $how just after a no',
      () async {
        final phone = threeCopies();
        final engine = phone.engine();
        await engine.scan().drain<void>();
        final best = await bestOf(engine);
        phone.bin.answers.add(BinAnswer.no);
        await engine.moveToBin([best]);
        how == 'deleted'
            ? phone.images.remove(int.parse(best))
            : phone.images[int.parse(best)] = FakeImage(bytes: 700);
        expect((await all(engine)).where((f) => f.tickedInAdvance), isEmpty);
      },
    );
  }

  test('an image that was edited after the person ticked it stays', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 3; id++)
        id: FakeImage(words: 'Good Morning\nHave a nice day', bytes: 1000 + id),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    phone.images[2] = FakeImage(words: 'Good Morning', bytes: 700);
    expect(await all(engine), hasLength(2));
    final moved = await engine.moveToBin(['1', '2']);
    expect(moved.changedIds, ['1']);
    expect(moved.failedIds, ['2']);
  });

  test('a phone that shows none of the images changes nothing', () async {
    final phone = threeCopies();
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final hidden = Map.of(phone.images);
    phone.images.clear();
    await all(engine);
    phone.images.addAll(hidden);
    expect(await all(engine), hasLength(3));
  });

  test('a copy of a video is not ticked once the one that stays was deleted '
      'in another app', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 3; id++)
        id: FakeImage(isVideo: true, content: 'song', bytes: 5000),
    });
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    Future<List<Finding>> videos() => engine.videos(limit: everything);
    final best = (await videos()).singleWhere((f) => f.isBestCopy).item.id;
    phone.images
      ..remove(int.parse(best))
      ..removeWhere((id, _) => id == (best == '3' ? 2 : 3));
    final left = await videos();
    expect(left, hasLength(1));
    expect(left.single.tickedInAdvance, isFalse);
  });
}
