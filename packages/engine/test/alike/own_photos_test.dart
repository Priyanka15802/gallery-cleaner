import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:engine/src/alike/own_photo_source.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';
import 'pictures.dart';

/// B78: the two places for the person's own photos.
void main() {
  setUpAll(sqfliteFfiInit);

  final day = DateTime(2026, 6, 10, 8);
  final somebody = CloserLook(
    faces: <FaceBox>[FaceBox(left: 0.4, top: 0.4, right: 0.6, bottom: 0.6)],
  );

  /// Each made once, because that takes a while.
  final sharp = photo(1), moved = photo(1, moveX: 6), other = photo(2);
  final soft = blurred(sharp, 2, 2), poor = blurred(other, 12, 12);
  final dark = photo(3, light: 0.05);

  late FakePhone phone;
  late _Photos photos;

  String nameAt(DateTime at) =>
      'IMG_${at.toIso8601String().substring(0, 19).replaceAll(RegExp('[-:]'), '').replaceAll('T', '_')}.jpg';

  /// Photos from the camera, by id: what is on them, and when they were taken.
  void camera(Map<int, (PhotoPixels, Duration)> taken) {
    phone = FakePhone(<int, FakeImage>{
      for (final MapEntry(key: id, value: (_, after)) in taken.entries)
        id: FakeImage(
          folder: 'DCIM/Camera/',
          name: nameAt(day.add(after)),
          bytes: 1000 * id,
          addedAt: day.add(after),
          changedAt: day.add(after).millisecondsSinceEpoch ~/ 1000,
        ),
    });
    addTearDown(phone.throwAway);
    photos = _Photos(phone, <int, PhotoPixels>{
      for (final MapEntry(key: id, value: (pixels, _)) in taken.entries)
        id: pixels,
    });
  }

  RealEngine open() => phone.engine(ownPhotos: photos);

  Future<RealEngine> looked() async {
    final engine = open();
    await engine.scan().drain<void>();
    await engine.lookAtOwnPhotos().drain<void>();
    return engine;
  }

  Future<List<List<String>>> groups(RealEngine engine) async => [
    for (final group in await engine.alikePhotos())
      [for (final shot in group.shots) shot.finding.item.id],
  ];

  Future<Map<String, bool>> poorOnes(RealEngine engine) async => {
    for (final shot in await engine.blurredPhotos())
      shot.finding.item.id: shot.goesWithOthers,
  };

  const second = Duration(seconds: 1), minute = Duration(minutes: 1);

  test('a new search from the start forgets nothing of it', () async {
    camera({
      1: (sharp, Duration.zero),
      2: (moved, second),
      3: (poor, minute * 5),
    });
    final engine = await looked();
    final found = await groups(engine);
    expect(found, hasLength(1));
    await engine.scan(fresh: true).drain<void>();
    expect(await groups(engine), found);
    expect(await poorOnes(engine), hasLength(1));
  });

  test('shots of one moment stand together, the sharpest first', () async {
    camera({
      1: (soft, Duration.zero),
      2: (sharp, second * 3),
      3: (moved, second * 5),
      4: (other, second * 8),
      // The same picture, but long after.
      5: (sharp, minute * 30),
    });
    final engine = await looked();
    final found = await groups(engine);
    expect(found, hasLength(1));
    expect(found.single, unorderedEquals(['1', '2', '3']));
    expect(found.single.last, '1');
    expect(phone.opened, isEmpty, reason: 'the search opens none of them');

    final shots = (await engine.alikePhotos()).single.shots;
    expect(shots.every((s) => s.goesWithOthers), isTrue);
    expect(shots.any((s) => s.finding.tickedInAdvance), isFalse);
    final summary = await engine.alikeSummary();
    expect((summary.groups, summary.count), (1, 2));
    expect(summary.bytes, 6000 - shots.first.finding.item.bytes);
    expect(await poorOnes(engine), isEmpty);
    for (final shelf in Shelf.values) {
      if (shelf == Shelf.protected) continue;
      expect(await engine.findings(shelf), isEmpty);
    }
  });

  test('photos more than a minute apart never do, nor in a chain', () async {
    camera({
      1: (sharp, Duration.zero),
      2: (moved, second * 40),
      3: (sharp, second * 80),
    });
    expect(await groups(await looked()), [
      unorderedEquals(['1', '2']),
    ]);
  });

  test('a favourite, an edited one and one brought back stay', () async {
    camera({for (var id = 1; id <= 5; id++) id: (sharp, second * id)});
    phone.images[2]!.isFavourite = true;
    phone.images[3]!.changedAt += 3600;
    final engine = await looked();
    await engine.moveToBin(['4']);
    expect((await groups(engine)).single, isNot(contains('4')));
    await engine.restoreFromBin(['4']);
    final shots = (await engine.alikePhotos()).single.shots;
    expect(
      {
        for (final shot in shots)
          if (!shot.goesWithOthers) shot.finding.item.id,
      },
      {'2', '3', '4'},
    );
  });

  test('a group ends when one is left, also by Keep', () async {
    camera({
      1: (sharp, Duration.zero),
      2: (sharp, second),
      3: (sharp, second * 2),
    });
    final engine = await looked();
    await engine.keep(['1']);
    expect((await groups(engine)).single, unorderedEquals(['2', '3']));
    await engine.moveToBin(['3']);
    expect(await groups(engine), isEmpty);
    expect((await engine.alikeSummary()).groups, 0);
  });

  test('blurred and dark photos, the oldest first', () async {
    camera({
      1: (dark, minute * 40),
      2: (poor, minute * 20),
      3: (sharp, Duration.zero),
      4: (poor, minute * 60),
      5: (poor, minute * 80),
    });
    phone.images[4]!.closer = somebody;
    phone.images[5]!.closer = null;
    final engine = await looked();
    expect(await poorOnes(engine), {
      '2': true,
      '1': true,
      '4': false,
      // Nobody knows whether somebody is on it.
      '5': false,
    });
    expect((await poorOnes(engine)).keys, ['2', '1', '4', '5']);
    final all = await engine.blurredPhotos();
    expect(all.any((s) => s.finding.tickedInAdvance), isFalse);
    expect(all[2].finding.guards, contains(Guard.faceInPhoto));
    expect((await engine.blurredSummary()).bytes, 12000);
    await engine.keep(['2']);
    expect((await engine.blurredSummary()).count, 3);
  });

  group('the last shot of a moment is not offered as a blurred one (B80)', () {
    Future<void> isKeptBack(RealEngine engine, String last) async {
      expect(await groups(engine), isEmpty);
      expect((await poorOnes(engine)).keys, isNot(contains(last)));
      expect(
        (await engine.blurredSummary()).count,
        (await engine.blurredPhotos()).length,
      );
    }

    /// Something else, taken right after, has the whole minute looked at again.
    Future<void> takeAnother(RealEngine engine) async {
      phone.images[9] = FakeImage(
        folder: 'DCIM/Camera/',
        name: nameAt(day.add(second * 9)),
        bytes: 9000,
        addedAt: day.add(second * 9),
        changedAt: day.add(second * 9).millisecondsSinceEpoch ~/ 1000,
      );
      photos.small[9] = photos.files[9] = photo(5);
      await engine.scan().drain<void>();
      photos.asked.clear();
      await engine.lookAtOwnPhotos().drain<void>();
      expect(photos.asked, contains(9));
      expect(photos.asked.length, greaterThan(1));
    }

    setUp(() {
      camera({
        1: (poor, Duration.zero),
        2: (poor, second),
        3: (poor, second * 2),
        // Has always been alone.
        4: (dark, minute * 30),
      });
    });

    test('when the others went to the bin, until they are back', () async {
      final engine = await looked();
      final [first, ...others] = (await groups(engine)).single;
      expect(others, hasLength(2));
      await engine.moveToBin(others);
      await isKeptBack(engine, first);
      expect(await poorOnes(engine), {'4': true});
      await engine.restoreFromBin(others);
      expect((await groups(engine)).single, unorderedEquals(['1', '2', '3']));
    });

    test('also when its minute is looked at again', () async {
      final engine = await looked();
      final [first, ...others] = (await groups(engine)).single;
      await engine.moveToBin(others);
      await takeAnother(engine);
      await isKeptBack(engine, first);
      await engine.restoreFromBin(others);
      expect((await groups(engine)).single, unorderedEquals(['1', '2', '3']));
    });

    test('when the others were deleted elsewhere', () async {
      final engine = await looked();
      final [first, ...others] = (await groups(engine)).single;
      others.map(int.parse).forEach(phone.images.remove);
      await engine.scan().drain<void>();
      await isKeptBack(engine, first);
      await takeAnother(engine);
      await isKeptBack(engine, first);
    });
  });

  group('C52, a fifth look at safety', () {
    FakeImage shotAt(Duration after, {String? name, int bytes = 5000}) =>
        FakeImage(
          folder: 'DCIM/Camera/',
          name: name ?? nameAt(day.add(after)),
          bytes: bytes,
          addedAt: day.add(after),
          changedAt: day.add(after).millisecondsSinceEpoch ~/ 1000,
        );

    Future<Set<String>> inOneTap(RealEngine engine) async => {
      for (final group in await engine.alikePhotos())
        for (final shot in group.shots.skip(1))
          if (shot.goesWithOthers) shot.finding.item.id,
    };

    test('one tap leaves out a shot that shows more at an edge', () async {
      // The camera has turned a little to the right, where somebody stands.
      camera({
        1: (sharp, Duration.zero),
        2: (blurred(photo(1, moveX: 50), 2, 2), second),
        3: (moved, second * 2),
      });
      final engine = await looked();
      final shots = (await engine.alikePhotos()).single.shots;
      expect(shots, hasLength(3));
      final [first, other, last] = [for (final s in shots) s.finding.item.id];
      expect(last, '2');
      expect(await inOneTap(engine), {other});
      // Whichever stays, the same rule holds for the next one.
      await engine.moveToBin([first]);
      expect(await inOneTap(engine), isEmpty);
    });

    for (final order in const <List<int>>[
      [1, 2, 3, 4],
      [1, 4, 3, 2],
    ]) {
      test(
        'also when the one we keep reaches as far, taken as $order',
        () async {
          final turned = photo(1, moveX: 50);
          final guest = (
            rgba: Uint8List.fromList(turned.rgba),
            width: turned.width,
            height: turned.height,
          );
          // Stands where the first shot shows nothing.
          for (var y = 130; y < 384; y++) {
            for (var x = 466; x < 508; x++) {
              guest.rgba.setAll(
                (y * 512 + x) * 4,
                (y ~/ 12).isEven ? const [210, 30, 95] : const [40, 30, 180],
              );
            }
          }
          final shown = <int, PhotoPixels>{
            1: soft,
            2: turned,
            3: soft,
            4: blurred(guest, 2, 2),
          };
          camera({
            for (final (place, id) in order.indexed)
              id: (shown[id]!, second * place),
          });
          final engine = await looked();
          final found = (await groups(engine)).single;
          expect(found.first, '2');
          expect(found, contains('4'));
          // The other two show more at the left.
          expect(await inOneTap(engine), isEmpty);
        },
      );
    }

    test(
      'two that are left and no longer look alike are not offered as blurred',
      () async {
        camera({
          1: (photo(6), Duration.zero),
          2: (photo(6, moveX: -36), second),
          3: (photo(6), second * 2),
          4: (photo(6, moveX: 36), second * 3),
        });
        final engine = await looked();
        expect(await groups(engine), hasLength(1));
        await engine.moveToBin(['1', '3']);
        phone.images[9] = shotAt(second * 9);
        photos.small[9] = photos.files[9] = photo(5);
        // What is on them this time stands for two that were close enough to a
        // third one, and are not to each other.
        for (final id in [2, 4]) {
          photos.small[id] = photos.files[id] = blurred(
            photo(id == 2 ? 6 : 7),
            12,
            12,
          );
        }
        await engine.scan().drain<void>();
        await engine.lookAtOwnPhotos().drain<void>();
        expect(await groups(engine), isEmpty);
        expect((await poorOnes(engine)).keys, isEmpty);
      },
    );

    test(
      'a last shot does not join others that it does not look like',
      () async {
        camera({1: (sharp, Duration.zero), 2: (sharp, second)});
        final engine = await looked();
        expect(await groups(engine), hasLength(1));
        // The first was changed in place, and a new one looks like that.
        final before = phone.images[1]!;
        phone.images[1] = shotAt(Duration.zero, name: before.name)
          ..changedAt = before.changedAt + 20;
        phone.images[3] = shotAt(second * 3);
        for (final id in [1, 3]) {
          photos.small[id] = photos.files[id] = other;
        }
        await engine.scan().drain<void>();
        await engine.lookAtOwnPhotos().drain<void>();
        expect((await groups(engine)).single, unorderedEquals(['1', '3']));
      },
    );

    test('a list that shows only some photos has nothing forgotten', () async {
      camera({
        1: (poor, Duration.zero),
        2: (poor, second),
        4: (sharp, minute * 30),
      });
      final engine = await looked();
      final last = (await groups(engine)).single.first;
      await engine.moveToBin([last == '1' ? '2' : '1']);
      // The person lets the app see one photo only, and then all again.
      final hidden = phone.images.remove(int.parse(last))!;
      phone.isPartly = true;
      await engine.scan().drain<void>();
      await engine.lookAtOwnPhotos().drain<void>();
      phone.images[int.parse(last)] = hidden;
      phone.isPartly = false;
      await engine.scan().drain<void>();
      await engine.lookAtOwnPhotos().drain<void>();
      expect(await poorOnes(engine), isEmpty);
    });

    group('after "Erase this app\'s data", with others still in the bin,', () {
      Future<RealEngine> erased() async {
        camera({
          1: (poor, Duration.zero),
          2: (poor, second),
          3: (poor, second * 2),
          4: (dark, minute * 30),
        });
        final engine = await looked();
        final shots = (await groups(engine)).single;
        await engine.moveToBin(shots.skip(1).toList());
        expect(await poorOnes(engine), {'4': true});
        await engine.wipeAppData();
        await engine.scan().drain<void>();
        await engine.lookAtOwnPhotos().drain<void>();
        return engine;
      }

      test('the last shot goes with no others', () async {
        final engine = await erased();
        final found = await poorOnes(engine);
        expect(found, hasLength(2));
        expect(found.remove('4'), isTrue);
        expect(found.values, [false]);
      });

      test('nothing does when the phone does not say what is there', () async {
        final engine = await erased();
        phone.bin.isSilent = true;
        expect((await poorOnes(engine)).values, [false, false]);
      });
    });

    test('what we moved ourselves holds back nothing beside it', () async {
      camera({1: (poor, Duration.zero), 2: (dark, second * 5)});
      final engine = await looked();
      expect(await poorOnes(engine), {'1': true, '2': true});
      await engine.moveToBin(['1']);
      expect(await poorOnes(engine), {'2': true});
    });

    // Before each move the app asks for all of them again.
    const everything = 1 << 30;

    for (final how in const ['deleted', 'moved to the bin', 'edited']) {
      test('no shot goes with others once the one that stays was $how in '
          'another app', () async {
        camera({
          1: (sharp, Duration.zero),
          2: (soft, second),
          3: (soft, second * 2),
        });
        final engine = await looked();
        expect((await groups(engine)).single.first, '1');
        expect(await inOneTap(engine), {'2', '3'});
        switch (how) {
          case 'deleted':
            phone.images.remove(1);
          case 'moved to the bin':
            phone.bin.inside.add(1);
          case _:
            final name = phone.images[1]!.name;
            phone.images[1] = shotAt(Duration.zero, name: name, bytes: 700);
        }
        final left = (await engine.alikePhotos(limit: everything)).single.shots;
        // Now one of these stays.
        expect({for (final s in left) s.finding.item.id}, {'2', '3'});
      });
    }

    test('nothing is offered once only one is left after that', () async {
      camera({1: (sharp, Duration.zero), 2: (soft, second)});
      final engine = await looked();
      phone.images.remove(1);
      expect(await engine.alikePhotos(limit: everything), isEmpty);
      expect(await engine.blurredPhotos(limit: everything), isEmpty);
    });

    test(
      'a favourite of another app goes with no others, on both pages',
      () async {
        camera({
          1: (sharp, Duration.zero),
          2: (soft, second),
          3: (dark, minute * 20),
          4: (dark, minute * 40),
        });
        final engine = await looked();
        expect(await inOneTap(engine), {'2'});
        expect(await poorOnes(engine), {'3': true, '4': true});
        phone.images[2]!.isFavourite = true;
        phone.images[3]!.isFavourite = true;
        await engine.alikePhotos(limit: everything);
        expect(await inOneTap(engine), isEmpty);
        final now = await engine.blurredPhotos(limit: everything);
        expect(
          {for (final s in now) s.finding.item.id: s.goesWithOthers},
          {'3': false, '4': true},
        );
      },
    );

    test(
      'after an update all are looked at again, and a last shot stays one',
      () async {
        camera({
          1: (poor, Duration.zero),
          2: (poor, second),
          3: (sharp, minute * 20),
          4: (sharp, minute * 20 + second),
        });
        final engine = await looked();
        final last = (await groups(engine)).last.first;
        await engine.moveToBin([last == '1' ? '2' : '1']);
        // As the first build with these pages left it.
        final db = await databaseFactoryFfiNoIsolate.openDatabase(
          '${phone.folder.path}/scan.db',
        );
        await db.execute('ALTER TABLE own_photos DROP COLUMN frame');
        await db.execute('UPDATE own_photos SET seen_by = 1');
        await db.close();
        final updated = open();
        await updated.scan().drain<void>();
        expect(await groups(updated), isEmpty);
        await updated.lookAtOwnPhotos().drain<void>();
        expect((await groups(updated)).single, unorderedEquals(['3', '4']));
        expect(await inOneTap(updated), hasLength(1));
        expect(await poorOnes(updated), isEmpty);
      },
    );

    test('the raw file of a shot stands beside nothing', () async {
      camera({1: (sharp, Duration.zero), 2: (sharp, second * 5)});
      phone.images[3] = shotAt(
        Duration.zero,
        name: phone.images[1]!.name!.replaceAll('.jpg', '.dng'),
      );
      photos.small[3] = photos.files[3] = sharp;
      final engine = await looked();
      expect((await groups(engine)).single, unorderedEquals(['1', '2']));
      expect(await poorOnes(engine), isEmpty);
    });
  });

  test('a small copy of the phone that is soft proves nothing', () async {
    camera({1: (sharp, Duration.zero)});
    photos.small[1] = poor;
    expect(await poorOnes(await looked()), isEmpty);
    expect(photos.freshly, [1]);
  });

  test('a paper is offered nowhere', () async {
    camera({
      1: (paper(), Duration.zero),
      2: (paper(), second),
      // Lying on a table.
      3: (sharp, minute * 20),
      4: (moved, minute * 20 + second),
      5: (poor, minute * 40),
    });
    phone.images[3]!.words = 'Example Hospital\nTotal Rs 450';
    phone.images[4]!.words = 'Example Hospital\nTotal Rs 450';
    phone.images[5]!.words = 'Tax Invoice\nTotal Rs 200';
    final engine = await looked();
    expect(await groups(engine), isEmpty);
    expect(await poorOnes(engine), isEmpty);
  });

  test('it waits for a search, and goes on where it was', () async {
    camera({for (var id = 1; id <= 4; id++) id: (sharp, minute * 20 * id)});
    final engine = open();
    final search = engine.scan().listen(null);
    final looks = <OwnPhotosLook>[];
    var isSearching = true;
    photos.beforeOpening = (_) async => expect(isSearching, isFalse);
    final over = Completer<void>();
    search.onDone(() {
      isSearching = false;
      over.complete();
    });
    await over.future;
    await for (final now in engine.lookAtOwnPhotos()) {
      looks.add(now);
      if (photos.asked.length >= 2) break;
    }
    expect(looks.first.done, 0);
    expect(looks.first.total, 4);

    // The app was closed meanwhile.
    final before = photos.asked.length;
    final last = await open().lookAtOwnPhotos().last;
    expect((last.done, last.total), (4, 4));
    expect(photos.asked, hasLength(lessThanOrEqualTo(before + 3)));
    expect(photos.asked.toSet(), {1, 2, 3, 4});

    // Nothing is left to open.
    photos.asked.clear();
    final again = await open().lookAtOwnPhotos().toList();
    expect((again.last.done, again.last.total), (4, 4));
    expect(photos.asked, isEmpty);
  });

  test('a new shot joins those that were seen before', () async {
    camera({1: (sharp, Duration.zero), 2: (other, minute * 20)});
    final engine = await looked();
    phone.images[3] = FakeImage(
      folder: 'DCIM/Camera/',
      name: nameAt(day.add(second * 4)),
      addedAt: day.add(second * 4),
      changedAt: day.add(second * 4).millisecondsSinceEpoch ~/ 1000,
    );
    photos.small[3] = moved;
    photos.asked.clear();
    await engine.scan().drain<void>();
    await engine.lookAtOwnPhotos().drain<void>();
    expect(photos.asked, [1, 3]);
    expect((await groups(engine)).single, unorderedEquals(['1', '3']));
  });

  test('one that never opens is left alone after three times', () async {
    camera({1: (sharp, Duration.zero), 2: (sharp, second), 3: (sharp, second)});
    photos.small.remove(2);
    for (var i = 0; i < 4; i++) {
      final last = await (await looked()).lookAtOwnPhotos().last;
      expect(last.done, last.total);
    }
    expect(photos.asked.where((id) => id == 2), hasLength(3));
    expect((await groups(open())).single, unorderedEquals(['1', '3']));
  });

  test('without photos, or when all is erased, it ends', () async {
    camera({1: (sharp, Duration.zero), 2: (sharp, second)});
    final engine = await looked();
    await engine.wipeAppData();
    expect(await groups(engine), isEmpty);
    phone.granted = false;
    expect(await engine.lookAtOwnPhotos().toList(), isEmpty);
  });
}

class _Photos implements OwnPhotoSource {
  _Photos(this.phone, Map<int, PhotoPixels> files)
    : small = Map.of(files),
      files = Map.of(files);

  final FakePhone phone;

  /// The phone's small copies, and the photos themselves.
  final Map<int, PhotoPixels> small;
  final Map<int, PhotoPixels> files;
  final List<int> asked = <int>[];
  final List<int> freshly = <int>[];
  Future<void> Function(int id)? beforeOpening;

  @override
  Future<PhotoPixels?> kept(String id) async {
    asked.add(int.parse(id));
    await beforeOpening?.call(int.parse(id));
    return small[int.parse(id)];
  }

  @override
  Future<PhotoPixels?> fresh(String id) async {
    freshly.add(int.parse(id));
    return files[int.parse(id)];
  }

  @override
  Future<CloserLook?> lookCloser(String id) async =>
      phone.images[int.parse(id)]!.closer;

  @override
  Future<ReadWords?> words(String id) async {
    final image = phone.images[int.parse(id)]!;
    if (image.words == null) throw PlatformException(code: 'gone');
    return (text: image.words!, seesUnread: image.hasStrangeWriting);
  }
}
