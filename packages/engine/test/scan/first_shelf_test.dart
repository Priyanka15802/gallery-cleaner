import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_phone.dart';

/// What the first shelf waits for, and what it does not (B65).
void main() {
  const morning = 'Good morning, have a lovely day';

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<bool> hasForwards(EngineApi engine) async =>
      (await engine.shelves()).any((s) => s.shelf != Shelf.protected);

  Future<int> ticked(EngineApi engine) async =>
      (await engine.shelves()).fold<int>(0, (sum, s) => sum + s.tickedCount);

  /// Waits for something that happens beside the test.
  Future<void> until(FutureOr<bool> Function() happens) async {
    for (var i = 0; i < 1000 && !await happens(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(await happens(), isTrue);
  }

  test('the first shelf is there before the list is complete, and nothing on '
      'it is ticked', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 1100; id++)
        id: FakeImage(words: morning, bytes: 1000 + id, pattern: id),
    });
    final engine = phone.engine();
    final secondPage = Completer<void>();
    phone.beforeListing = (beforeId) async {
      if (beforeId != null) await secondPage.future;
    };
    final scan = engine.scan().listen((_) {});
    await until(() => hasForwards(engine));
    await until(() => phone.opened.length > 20);
    expect(await ticked(engine), 0);
    expect(phone.closer, isEmpty);
    secondPage.complete();
    await until(() async => await ticked(engine) > 0);
    await engine.cancelScan();
    await scan.cancel();
  });

  test('an image of the first page whose copy is on the last is not ticked '
      'before both are known', () async {
    final phone = phoneWith({
      // The larger one is the copy that stays, and it is listed last.
      1: FakeImage(words: morning, bytes: 77, content: 'a', pattern: 9),
      for (var id = 2; id <= 600; id++)
        id: FakeImage(folder: 'DCIM/Camera/', bytes: 1000 + id),
      700: FakeImage(
        words: morning,
        bytes: 77,
        content: 'a',
        pattern: 9,
        addedAt: DateTime(2026, 6, 9),
      ),
    });
    final engine = phone.engine();
    // 700 is the older one, so it stays.
    var wasTicked = false;
    await for (final _ in engine.scan()) {
      for (final shelf in await engine.shelves()) {
        for (final f in await engine.findings(shelf.shelf)) {
          if (f.item.id == '700' && f.tickedInAdvance) wasTicked = true;
        }
      }
    }
    expect(phone.opened, contains(700));
    expect(wasTicked, isFalse);
    final now = {
      for (final shelf in await engine.shelves())
        for (final f in await engine.findings(shelf.shelf)) f.item.id: f,
    };
    expect(now['700']!.isBestCopy, isTrue);
    expect(now['1']!.tickedInAdvance, isTrue);
  });

  test(
    'copies are shown as soon as some are certain, and none is ticked yet',
    () async {
      final phone = phoneWith({
        for (var id = 1; id <= 40; id++)
          id: FakeImage(
            words: morning,
            bytes: 1 + id ~/ 2,
            content: '${id ~/ 2}',
          ),
      });
      final engine = phone.engine();
      final rest = Completer<void>();
      phone.beforeHashing = (_) async {
        if (phone.hashed.length > 8) await rest.future;
      };
      // The app asks only when it hears of a step.
      var wasTold = false;
      final scan = engine.scan().listen((_) async {
        final shelves = await engine.shelves();
        if (shelves.any((s) => s.shelf == Shelf.copies)) wasTold = true;
      });
      await until(() => wasTold);
      expect(await ticked(engine), lessThanOrEqualTo(2));
      expect(
        phone.opened,
        everyElement(anyOf(1, 40)),
        reason: 'only those two have a size of their own',
      );
      rest.complete();
      await scan.asFuture<void>();
      expect(await ticked(engine), 21);
    },
  );

  test('the first image does not wait for its second look', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 3; id++)
        id: FakeImage(words: morning, bytes: 1000 + id),
    });
    final engine = phone.engine();
    final look = Completer<void>();
    phone.beforeLooking = (_) => look.future;
    final scan = engine.scan().listen((_) {});
    await until(() => hasForwards(engine));
    expect(await ticked(engine), 0);
    look.complete();
    await scan.asFuture<void>();
    expect(await ticked(engine), 3);
    expect(phone.closer, unorderedEquals([1, 2, 3]), reason: 'once each');
  });

  test('stopped while the list is read, it goes on later and leaves nothing '
      'out', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 700; id++)
        id: FakeImage(
          words: id > 650 ? morning : '',
          folder: id > 650 ? whatsapp : 'DCIM/Camera/',
          bytes: 1000 + id,
          pattern: id,
        ),
    });
    final engine = phone.engine();
    final secondPage = Completer<void>();
    phone.beforeListing = (beforeId) async {
      if (beforeId != null) await secondPage.future;
    };
    ScanProgress? last;
    final scan = engine.scan().listen((now) => last = now);
    final ended = scan.asFuture<void>();
    await until(() => phone.opened.length > 4);
    await engine.cancelScan();
    // It does not wait for the phone's next page.
    await ended;
    secondPage.complete();
    expect(last!.stage, ScanStage.cancelled);

    final end = await engine.scan().last;
    expect((end.stage, end.done, end.total), (ScanStage.done, 700, 700));
    expect(await ticked(engine), 50);
  });

  test(
    'losing the permission while the list is read ends the search',
    () async {
      final phone = phoneWith({
        for (var id = 1; id <= 700; id++)
          id: FakeImage(words: morning, bytes: 1000 + id),
      });
      phone.beforeListing = (beforeId) async {
        if (beforeId == null) return;
        await until(() => phone.opened.isNotEmpty);
        phone.granted = false;
        throw StateError('no permission');
      };
      final errors = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = errors);
      expect((await phone.engine().scan().last).stage, ScanStage.failed);
    },
  );

  test('everything is loaded while the person answers the question', () async {
    final phone = phoneWith({1: FakeImage(words: morning)})
      ..granted = false
      ..asked = false;
    final engine = phone.engine();
    expect(await engine.access(), PhotoAccess.notAsked);
    await until(() => phone.warmedUp == 1);
    expect(await engine.requestAccess(), PhotoAccess.full);
    await engine.scan().drain<void>();
    expect(phone.warmedUp, 1);
    expect(phone.opened, [1]);
  });

  test('nothing is loaded ahead for whoever was here before', () async {
    final phone = phoneWith({1: FakeImage(words: morning)});
    expect(await phone.engine().access(), PhotoAccess.full);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(phone.warmedUp, 0);
  });

  test(
    'it says which image is being opened, never one from the camera',
    () async {
      final phone = phoneWith({
        1: FakeImage(words: morning, bytes: 7, content: 'a'),
        2: FakeImage(words: morning, bytes: 7, content: 'b'),
        3: FakeImage(words: morning, bytes: 8),
        4: FakeImage(folder: 'DCIM/Camera/', bytes: 7),
      });
      final engine = phone.engine();
      final seen = <String>{};
      final alsoSeen = <String>{};
      // As the app asks for it, and more than one may listen.
      final LookingApi looking = engine;
      looking.lookingAt.listen(seen.add);
      looking.lookingAt.listen(alsoSeen.add);
      await engine.scan().drain<void>();
      expect(seen, {'1', '2', '3'});
      expect(alsoSeen, seen);
    },
  );

  test('the first tick comes once the list is complete, also while others are '
      'still open', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 600; id++)
        id: FakeImage(words: morning, bytes: 1000 + id, pattern: id),
    });
    final engine = phone.engine();
    final secondPage = Completer<void>();
    final slow = Completer<void>();
    phone.beforeListing = (beforeId) async {
      if (beforeId != null) await secondPage.future;
    };
    phone.beforeReading = (_) async {
      if (phone.read.length >= 3) await slow.future;
    };
    var told = 0;
    final scan = engine.scan().listen((now) => told = now.foundCount);
    await until(() => phone.opened.length > 4);
    expect(await ticked(engine), 0);
    secondPage.complete();
    await until(() => told == 1);
    slow.complete();
    await engine.cancelScan();
    await scan.cancel();
  });

  test('files are compared while an image is still open', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 4; id++)
        id: FakeImage(words: morning, bytes: 7, content: 'a'),
      for (var id = 5; id <= 600; id++)
        id: FakeImage(words: morning, bytes: 1000 + id, pattern: id),
    });
    final engine = phone.engine();
    final slow = Completer<void>();
    phone.beforeReading = (_) => slow.future;
    final scan = engine.scan().listen((_) {});
    await until(() => phone.hashed.isNotEmpty);
    expect(phone.read, isEmpty);

    // A listener that leaves now ends both.
    slow.complete();
    await scan.cancel();
    final (opened, hashed) = (phone.opened.length, phone.hashed.length);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect((phone.opened.length, phone.hashed.length), (opened, hashed));
    expect((await engine.scan().last).done, 600);
  });
}
