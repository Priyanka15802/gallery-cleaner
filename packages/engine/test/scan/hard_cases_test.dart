import 'dart:async';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/messages.g.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';
import 'old_database.dart';

const String morning = 'Good Morning\nHave a nice day';

void main() {
  setUpAll(sqfliteFfiInit);

  final reported = <FlutterErrorDetails>[];
  setUp(() {
    reported.clear();
    final before = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = before);
  });

  FakePhone greetings(int count) {
    final phone = FakePhone({
      for (var id = 1; id <= count; id++)
        id: FakeImage(
          words: morning,
          bytes: 1000 + id,
          addedAt: DateTime(2026, 6, 10, 8, id),
        ),
    });
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<int> onShelves(RealEngine engine) async =>
      (await engine.shelves()).fold<int>(0, (sum, s) => sum + s.count);

  /// While the phone is full, nothing can be written to the scan's database.
  /// Here even `shelves()` fails then, because it opens a transaction. On a real
  /// phone it works, see `hard_cases_on_emulator.sh`.
  Future<void> setFull(FakePhone phone, bool isFull) async {
    // The same connection as the engine's.
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    await db.execute('PRAGMA query_only = ${isFull ? 'ON' : 'OFF'}');
  }

  test('no images at all', () async {
    final engine = greetings(0).engine();
    for (var i = 0; i < 2; i++) {
      final last = await engine.scan().last;
      expect((last.stage, last.done, last.total), (ScanStage.done, 0, 0));
    }
    expect(await engine.shelves(), isEmpty);
    expect(await engine.festivals(), isEmpty);
    expect(await engine.findings(Shelf.copies), isEmpty);
    expect((await engine.moveToBin([])).changedIds, isEmpty);
    expect((await engine.emptyBin()).changedIds, isEmpty);
    expect((await engine.binState()).count, 0);
  });

  group('a phone that lists nothing for a moment', () {
    test('is asked again, and the images are found', () async {
      final phone = greetings(3)..emptyAnswers = 2;
      expect((await phone.engine().scan().last).foundCount, 3);
      expect(phone.emptyAnswers, 0);
    });

    test('loses nothing that an earlier search has found', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      phone
        ..opened.clear()
        // More than one reading of the list puts up with.
        ..emptyAnswers = phone.emptyWaits.length + 2;
      expect((await engine.scan().last).foundCount, 3);
      expect(phone.emptyAnswers, 0);
      expect(phone.opened, isEmpty);
    });

    test('is believed in the end, when the person has emptied it', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      phone.images.clear();
      final last = await engine.scan().last;
      expect((last.stage, last.total), (ScanStage.done, 0));
      expect(await engine.shelves(), isEmpty);
    });
  });

  group('an app that is closed while images are open', () {
    /// Opens the app, and closes it when the image [onOpening] is opened. The
    /// open images never answer. Null when the search came to its end.
    Future<int?> closeAt(
      FakePhone phone,
      bool Function(int id) onOpening,
    ) async {
      final closed = Completer<int?>();
      phone.beforeOpening = (id) {
        if (closed.isCompleted) return Completer<void>().future;
        if (!onOpening(id)) return Future.value();
        closed.complete(id);
        return Completer<void>().future;
      };
      unawaited(
        phone.engine().scan().drain<void>().then((_) {
          if (!closed.isCompleted) closed.complete(null);
        }),
      );
      return closed.future;
    }

    test('leaves none out, however soon it is closed each time', () async {
      final phone = greetings(20);
      for (var i = 0; i < 5; i++) {
        await closeAt(phone, (_) => true);
      }
      phone.beforeOpening = null;
      final last = await phone.engine().scan().last;
      expect((last.done, last.foundCount), (20, 20));
      expect(await onShelves(phone.engine()), 20);
    });

    test('leaves none out when the phone was full before it', () async {
      final phone = greetings(8);
      await closeAt(phone, (_) => true);
      await closeAt(phone, (_) => true);
      phone.beforeOpening = (_) => setFull(phone, true);
      expect((await phone.engine().scan().last).stage, ScanStage.failed);
      // Closed before there was room to write that no image was at fault.
      await setFull(phone, false);
      phone.beforeOpening = null;
      expect((await phone.engine().scan().last).foundCount, 8);
    });

    test(
      'an image that brings the app down is left out, and only this one',
      () async {
        final phone = greetings(30);
        var closings = 0;
        while (await closeAt(phone, (id) => id == 11) != null) {
          closings++;
          expect(closings, lessThan(10));
        }
        expect(closings, 3);
        expect(phone.opened.where((id) => id == 11), hasLength(3));
        expect(await onShelves(phone.engine()), 29);
      },
    );

    test('those left out before an update get their turn again', () async {
      final phone = greetings(3);
      await closeAt(phone, (_) => true);
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
      );
      await db.execute('UPDATE images SET tries = 3');
      await forgetArrivals(db);
      await db.execute('PRAGMA user_version = 11');
      await db.close();
      phone.beforeOpening = null;
      expect((await phone.engine().scan().last).foundCount, 3);
    });

    test('the same while images wait for a second look', () async {
      final phone = greetings(20);
      for (final image in phone.images.values) {
        image.closer = null;
      }
      await phone.engine().scan().drain<void>();
      for (final image in phone.images.values) {
        image.closer = const CloserLook();
      }
      for (var i = 0; i < 4; i++) {
        final closed = Completer<void>();
        phone.beforeLooking = (_) {
          if (!closed.isCompleted) closed.complete();
          return Completer<void>().future;
        };
        unawaited(phone.engine().scan().drain<void>());
        await closed.future;
      }
      phone.beforeLooking = null;
      expect((await phone.engine().scan().last).foundCount, 20);
    });
  });

  group('a full phone', () {
    test('ends the scan, keeps what was found, and it goes on later', () async {
      final phone = greetings(40);
      final engine = phone.engine();
      phone.beforeOpening = (id) async {
        if (id == 20) await setFull(phone, true);
      };
      // More often than an image is tried.
      for (var i = 0; i < 5; i++) {
        expect((await engine.scan().last).stage, ScanStage.failed);
      }
      expect(reported, hasLength(5));
      expect(
        reported.map((details) => '${details.exception}'),
        everyElement(matches(r'^The database failed with code \d+\.$')),
        reason: 'the log must not repeat the words on an image',
      );

      phone.beforeOpening = null;
      await setFull(phone, false);
      expect(await onShelves(engine), inInclusiveRange(8, 24));
      final last = await engine.scan().last;
      expect((last.stage, last.foundCount), (ScanStage.done, 40));
      expect(await onShelves(engine), 40);
    });

    test('costs no image its tries, however often it happens', () async {
      final phone = greetings(8);
      final engine = phone.engine();
      phone.beforeOpening = (id) => setFull(phone, true);
      for (var i = 0; i < 5; i++) {
        expect((await engine.scan().last).stage, ScanStage.failed);
        await setFull(phone, false);
      }
      phone.beforeOpening = null;
      expect((await engine.scan().last).foundCount, 8);
    });

    test('ends the scan also while images wait for a second look', () async {
      final phone = greetings(3);
      for (final image in phone.images.values) {
        image.closer = null;
      }
      final engine = phone.engine();
      expect((await engine.scan().last).stage, ScanStage.done);

      for (final image in phone.images.values) {
        image.closer = const CloserLook();
      }
      phone.beforeLooking = (id) => setFull(phone, true);
      expect((await engine.scan().last).stage, ScanStage.failed);
      phone.beforeLooking = null;
      await setFull(phone, false);
      expect((await engine.scan().last).stage, ScanStage.done);
    });

    test('ends the scan also while files are compared', () async {
      final phone = FakePhone({
        for (var id = 1; id <= 12; id++)
          id: FakeImage(words: 'Good Morning', bytes: id < 3 ? 7 : id * 100),
      });
      addTearDown(phone.throwAway);
      final engine = phone.engine();
      phone.beforeHashing = (id) =>
          Future<void>.delayed(const Duration(milliseconds: 200));
      phone.beforeOpening = (id) => setFull(phone, true);
      expect((await engine.scan().last).stage, ScanStage.failed);
      phone.beforeOpening = null;
      await setFull(phone, false);
      expect((await engine.scan().last).stage, ScanStage.done);
    });

    test('when even the database cannot be opened, the scan fails and says so '
        'without an error', () async {
      final phone = greetings(3);
      final blocked = Directory('${phone.folder.path}/scan.db')..createSync();
      final engine = phone.engine();
      final progress = await engine.scan().toList();
      expect(progress.single.stage, ScanStage.failed);
      expect((await engine.scanVideos().last).stage, ScanStage.failed);

      blocked.deleteSync();
      expect((await engine.scan().last).foundCount, 3);
    });

    test('can still bring images back and empty its bin', () async {
      final phone = greetings(4);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      await engine.moveToBin(['1', '2', '3']);

      await setFull(phone, true);
      expect((await engine.binState()).count, 3);
      expect((await engine.restoreFromBin(['1'])).changedIds, ['1']);
      expect((await engine.binState()).count, 2);
      final emptied = await engine.emptyBin();
      expect(emptied.changedIds, ['2', '3']);
      expect(emptied.bytes, 2005);
      expect((await engine.binState()).count, 0);

      await setFull(phone, false);
      expect((await engine.binState()).count, 0);
      expect(await onShelves(engine), 2);
    });

    test('moves nothing that it cannot remember', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      await setFull(phone, true);
      final result = await engine.moveToBin(['1', '2']);
      expect(result.changedIds, isEmpty);
      expect(result.failedIds, ['1', '2']);
      expect(result.cancelledByPerson, isFalse);
      expect(phone.bin.questions, isEmpty, reason: 'the person is not asked');
    });

    test('says what moved, also when it fills up meanwhile', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      phone.bin.whileAsking = () => setFull(phone, true);
      expect((await engine.moveToBin(['1', '2'])).changedIds, ['1', '2']);
      phone.bin.whileAsking = null;
      await setFull(phone, false);
      expect((await engine.binState()).count, 2);
      expect(await onShelves(engine), 1);
    });
  });

  group('the permission is taken away', () {
    test('while the phone lists its images', () async {
      final phone = _Forgetful({
        for (var id = 1; id <= 1200; id++)
          id: FakeImage(folder: 'DCIM/Camera/', bytes: 1000 + id),
      });
      addTearDown(phone.throwAway);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      expect(await onShelves(engine), 1200);

      phone.pagesLeft = 1;
      expect((await engine.scan().last).stage, ScanStage.failed);
      expect(await onShelves(engine), 1200, reason: 'they did not leave');

      phone
        ..pagesLeft = null
        ..granted = true;
      expect((await engine.scan().last).stage, ScanStage.done);
    });

    test('while it lists its videos', () async {
      final phone = greetings(0);
      for (var id = 1; id <= 5; id++) {
        phone.images[id] = FakeImage(isVideo: true, bytes: 1000 + id);
      }
      final engine = phone.engine();
      await engine.scanVideos().drain<void>();
      phone.videos.afterPage = () => phone.videos.granted = false;
      expect((await engine.scanVideos().last).stage, ScanStage.failed);
      phone.videos.afterPage = null;
      expect(await engine.videos(), hasLength(5));
    });

    test('again and again, and no image is left out in the end', () async {
      final phone = greetings(8);
      final engine = phone.engine();
      for (var i = 0; i < 5; i++) {
        phone
          ..granted = true
          ..beforeOpening = (id) async {
            phone.granted = false;
            throw PlatformException(code: 'SecurityException');
          };
        expect((await engine.scan().last).stage, ScanStage.failed);
      }
      phone
        ..granted = true
        ..beforeOpening = null;
      expect((await engine.scan().last).foundCount, 8);
    });
  });
}

/// Answers a few pages and then loses the permission. Android then lists
/// nothing, without an error.
class _Forgetful extends FakePhone {
  _Forgetful(super.images);

  int? pagesLeft;

  @override
  Future<List<GalleryRow>> listImages(int? beforeId, int limit) async {
    final left = pagesLeft;
    if (left == null) return super.listImages(beforeId, limit);
    if (left == 0) {
      granted = false;
      return <GalleryRow>[];
    }
    pagesLeft = left - 1;
    return super.listImages(beforeId, limit);
  }
}
