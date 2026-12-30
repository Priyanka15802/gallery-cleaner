import 'package:contracts/contracts.dart';
import 'package:test/test.dart';

FakeEngine engine({bool iPhone = false, PhotoAccess? access}) => FakeEngine(
      count: 600,
      tick: Duration.zero,
      startAccess: access ?? PhotoAccess.full,
      behavesLikeIPhone: iPhone,
    );

void main() {
  test('a scan ends with done and counts every item', () async {
    final steps = await engine().scan().toList();
    expect(steps.last.stage, ScanStage.done);
    expect(steps.last.done, steps.last.total);
    expect(steps.where((s) => s.isFinished), hasLength(1));
  });

  test('a scan can rest, says why, and goes on by itself', () async {
    final e = engine();
    var rested = 0;
    ScanProgress? before;
    await for (final now in e.scan()) {
      if (now.isFinished) {
        expect(now.stage, ScanStage.done);
        expect(now.rest, isNull);
      } else if (now.rest != null) {
        expect(now.rest, ScanRest.phoneIsHot);
        expect(now.done, before!.done);
        if (++rested == 3) e.rest = null;
      } else if (rested == 0 && now.stage == ScanStage.reading) {
        e.rest = ScanRest.phoneIsHot;
      }
      before = now;
    }
    expect(rested, 3);
    expect(before!.done, before.total);
  });

  test('a scan without permission fails and finds nothing', () async {
    final e = engine(access: PhotoAccess.denied);
    expect((await e.scan().toList()).single.stage, ScanStage.failed);
    expect(await e.shelves(), isEmpty);
  });

  test('protected, devotional and unsure items are never ticked', () async {
    final e = engine();
    await e.scan().drain<void>();
    for (final s in await e.shelves()) {
      final items = await e.findings(s.shelf, limit: 10000);
      expect(items, hasLength(s.count));
      expect(items.where((f) => f.tickedInAdvance), hasLength(s.tickedCount));
      if (<Shelf>{
        Shelf.protected,
        Shelf.devotional,
        Shelf.notSure,
      }.contains(s.shelf)) {
        expect(s.tickedCount, 0);
      }
    }
  });

  test('the best copy and anything guarded are never ticked', () async {
    final e = engine();
    await e.scan().drain<void>();
    final copies = await e.findings(Shelf.copies, limit: 10000);
    expect(copies.where((f) => f.isBestCopy), isNotEmpty);
    expect(copies.where((f) => f.isBestCopy && f.tickedInAdvance), isEmpty);
    final first = copies.firstWhere((f) => f.tickedInAdvance);
    await e.keep(<String>[first.item.id]);
    final again = await e.findings(Shelf.copies, limit: 10000);
    final kept = again.firstWhere((f) => f.item.id == first.item.id);
    expect(kept.tickedInAdvance, isFalse);
  });

  test('moving to the bin does not free space until it is emptied', () async {
    final e = engine();
    await e.scan().drain<void>();
    final items = await e.findings(Shelf.goodMorning, limit: 20);
    final ids = items.map((f) => f.item.id).toList();
    final moved = await e.moveToBin(ids);
    expect(moved.changedIds, ids);
    expect((await e.binState()).bytes, moved.bytes);
    await e.restoreFromBin(ids.take(5).toList());
    expect((await e.binState()).count, 15);
    final freed = await e.emptyBin();
    expect(freed.changedIds, hasLength(15));
    expect((await e.binState()).count, 0);
  });

  test('an iPhone cannot restore or empty the bin from the app', () async {
    final e = engine(iPhone: true);
    await e.scan().drain<void>();
    final ids = (await e.findings(
      Shelf.goodMorning,
      limit: 3,
    ))
        .map((f) => f.item.id)
        .toList();
    await e.moveToBin(ids);
    expect((await e.binState()).canRestoreInApp, isFalse);
    expect((await e.restoreFromBin(ids)).failedIds, ids);
    expect((await e.emptyBin()).changedIds, isEmpty);
    expect((await e.binState()).count, 3);
  });

  test('saying no in the system box changes nothing', () async {
    final e = engine()..personSaysNo = true;
    await e.scan().drain<void>();
    final ids = (await e.findings(
      Shelf.goodMorning,
      limit: 3,
    ))
        .map((f) => f.item.id)
        .toList();
    expect((await e.moveToBin(ids)).cancelledByPerson, isTrue);
    expect((await e.binState()).count, 0);
  });

  test('a cancelled scan continues from where it stopped', () async {
    final e = engine();
    ScanProgress? last;
    await for (final p in e.scan()) {
      last = p;
      if (p.done > 100) await e.cancelScan();
    }
    expect(last!.stage, ScanStage.cancelled);
    final next = await e.scan().first;
    expect(next.done, last.done);
  });

  test('the list alone says where the images came from', () async {
    int sum(Map<MediaSource, int> counts) =>
        counts.values.fold(0, (total, n) => total + n);

    final e = engine();
    expect(await e.imagesBySource(), isEmpty);
    final listed = await e.scan().first;
    expect(listed.stage, ScanStage.listing);
    expect(sum(await e.imagesBySource()), listed.total);

    await e.scan().drain<void>();
    final shelf = (await e.shelves()).first.shelf;
    final ids = <String>[for (final f in await e.findings(shelf)) f.item.id];
    await e.moveToBin(ids);
    expect(sum(await e.imagesBySource()), listed.total - ids.length);

    await e.wipeAppData();
    expect(await e.imagesBySource(), isEmpty);
  });

  test('the list alone says where the space is', () async {
    final e = engine();
    expect(await e.spaceBySource(), isEmpty);
    await e.scan().first;
    final counts = await e.imagesBySource();
    final space = await e.spaceBySource();
    expect(space.keys, unorderedEquals(counts.keys));
    for (final place in space.entries) {
      expect(place.value.count, counts[place.key]);
      expect(place.value.bytes, isPositive);
    }
  });

  test('a year is told in numbers, also after a clean', () async {
    final e = engine();
    expect(await e.year(2026), isNull);
    await e.scan().drain<void>();
    final year = await e.year(2026);
    expect(year, isNotNull);
    expect(year!.total, isPositive);
    expect(year.byMonth, hasLength(12));
    expect(year.byMonth.fold<int>(0, (sum, n) => sum + n), year.total);
    expect(year.counts.keys, isNot(contains(Shelf.devotional)));
    expect(year.busiestDay?.year, 2026);
    expect(year.busiestDayCount, isPositive);
    expect(year.topFestivalKey, isNotNull);

    final some = await e.findings(Shelf.goodMorning);
    await e.moveToBin(<String>[for (final f in some) f.item.id]);
    expect((await e.year(2026))!.total, year.total);
    expect(await e.year(1999), isNull);
  });

  test('old screenshots come first and are never ticked', () async {
    final e = engine();
    expect((await e.screenshotSummary()).count, 0);
    await e.scan().drain<void>();
    final before = await e.screenshotSummary();
    expect(before.count, isPositive);
    expect(before.keptSafeCount, isPositive);
    final all = await e.screenshots(limit: 1000);
    expect(all, hasLength(before.count));
    expect(all.any((f) => f.tickedInAdvance), isFalse);
    expect(all.first.item.addedAt.isBefore(all.last.item.addedAt), isTrue);

    await e.keep(<String>[all.first.item.id]);
    final result = await e.moveToBin(<String>[all.last.item.id]);
    expect(result.changedIds, hasLength(1));
    expect(result.bytes, all.last.item.bytes);
    final after = await e.screenshotSummary();
    expect(after.count, before.count - 2);
    expect(after.keptSafeCount, before.keptSafeCount + 1);
  });

  test('posters come oldest first and are never ticked', () async {
    final e = engine();
    expect((await e.posterSummary()).count, 0);
    await e.scan().drain<void>();
    final before = await e.posterSummary();
    expect(before.count, isPositive);
    final all = await e.posters(limit: 1000);
    expect(all, hasLength(before.count));
    expect(all.any((f) => f.tickedInAdvance), isFalse);
    expect(all.first.item.addedAt.isBefore(all.last.item.addedAt), isTrue);

    await e.keep(<String>[all.first.item.id]);
    final result = await e.moveToBin(<String>[all.last.item.id]);
    expect(result.changedIds, hasLength(1));
    expect(result.bytes, all.last.item.bytes);
    expect((await e.posterSummary()).count, before.count - 2);
  });

  test('news, tips and messages come oldest first and are never ticked',
      () async {
    final e = engine();
    expect((await e.newsSummary()).count, 0);
    await e.scan().drain<void>();
    final before = await e.newsSummary();
    expect(before.count, isPositive);
    final all = await e.news(limit: 1000);
    expect(all, hasLength(before.count));
    expect(all.any((f) => f.tickedInAdvance), isFalse);
    expect(all.first.item.addedAt.isBefore(all.last.item.addedAt), isTrue);
    final posters = {for (final f in await e.posters(limit: 1000)) f.item.id};
    expect(all.where((f) => posters.contains(f.item.id)), isEmpty);

    await e.keep(<String>[all.first.item.id]);
    final result = await e.moveToBin(<String>[all.last.item.id]);
    expect(result.changedIds, hasLength(1));
    expect(result.bytes, all.last.item.bytes);
    expect((await e.newsSummary()).count, before.count - 2);
  });

  test('an own photo from an earlier year, and not one that was refused',
      () async {
    final day = DateTime(2026, 12, 27);
    final e = engine();
    final first = await e.ownPhoto(day);
    expect(first?.source, MediaSource.camera);
    expect(first!.addedAt.year, lessThan(day.year));
    final second = await e.ownPhoto(day, without: <String>{first.id});
    expect(second?.id, isNot(first.id));
    final closed = engine(access: PhotoAccess.denied);
    expect(await closed.ownPhoto(day), isNull);
  });

  test('a notice after the search is there only when it was asked for',
      () async {
    final reminders = FakeReminders(phoneAllows: false);
    expect(await reminders.searchNotice(), ReminderStatus.off);
    final answer = await reminders.tellWhenDone(
      channelName: 'Search finished',
      title: 'The search is done',
      body: '{count} images are ready for you.',
      bodyWithNone: 'Nothing new to clear.',
    );
    expect(answer, ReminderStatus.blocked);
    reminders.phoneAllows = true;
    expect(await reminders.searchNotice(), ReminderStatus.on);
    expect(await reminders.status(), ReminderStatus.off);
    await reminders.dontTell();
    expect(await reminders.searchNotice(), ReminderStatus.off);
  });

  test('buying Pro changes the status once', () async {
    final store = FakeStore();
    expect(await store.status().first, ProStatus.free);
    expect(await store.buy(), PurchaseOutcome.bought);
    expect(await store.status().first, ProStatus.pro);
    expect(await store.buy(), PurchaseOutcome.alreadyOwned);
  });

  test('reminders are on only when the phone allows notices', () async {
    final reminders = FakeReminders(phoneAllows: false);
    expect(await reminders.status(), ReminderStatus.off);
    final answer = await reminders.turnOn(
      channelName: 'Festival reminders',
      title: 'After the festival',
      body: '{count} new images have come in.',
      bodyWithoutCount: 'Time for a look at the new images?',
    );
    expect(answer, ReminderStatus.blocked);
    reminders.phoneAllows = true;
    expect(await reminders.status(), ReminderStatus.on);
    await reminders.turnOff();
    expect(await reminders.status(), ReminderStatus.off);
  });

  test('a search behind other apps keeps the words it was given', () async {
    final e = engine();
    expect(await e.goesOnBehind(), isTrue);
    expect(e.behindWords, isNull);
    await e.nameSearchBehind(
      channelName: 'Search',
      title: 'Looking',
      stop: 'End',
    );
    expect(e.behindWords?.title, 'Looking');
    e.behind = false;
    expect(await e.goesOnBehind(), isFalse);
  });

  test('a search says which image it opens, never one from the camera',
      () async {
    final e = engine();
    final seen = <String>[];
    e.lookingAt.listen(seen.add);
    await e.scan().drain<void>();
    expect(seen, isNotEmpty);
    expect(seen.toSet(), hasLength(seen.length));
    expect(await e.thumbnail(seen.first), isNotNull);
    for (final shelf in await e.shelves()) {
      for (final f in await e.findings(shelf.shelf, limit: 5000)) {
        if (f.item.source == MediaSource.camera) {
          expect(seen, isNot(contains(f.item.id)));
        }
      }
    }
  });

  group('the careful look for people', () {
    test('goes on until nothing waits, and only on Take a look', () async {
      final e = engine();
      await e.scan().drain<void>();
      final looks = await e.lookCarefully().toList();
      expect(looks.first.passed, isEmpty);
      expect(looks.first.waiting, greaterThan(10));
      for (var i = 1; i < looks.length; i++) {
        expect(looks[i].passed, containsAll(looks[i - 1].passed));
      }
      expect(looks.last.waiting, 0);
      expect(looks.last.passed, hasLength(looks.first.waiting));
      final shelf = <String, Finding>{
        for (final f in await e.findings(Shelf.notSure, limit: 10000))
          f.item.id: f,
      };
      for (final id in looks.last.passed) {
        expect(shelf[id]!.confidence, allOf(greaterThan(40), isNot(50)));
      }
      expect((await e.lookCarefully().toList()).single.waiting, 0);
    });

    test('ends when nobody listens, and goes on later', () async {
      final e = engine();
      await e.scan().drain<void>();
      final some = await e.lookCarefully().take(3).last;
      expect(some.passed, isNotEmpty);
      expect(some.waiting, greaterThan(0));
      expect((await e.lookCarefully().first).passed, containsAll(some.passed));
    });
  });

  group("the person's own photos", () {
    test('are looked at after a search, and never ticked', () async {
      final e = engine();
      expect(await e.lookAtOwnPhotos().toList(), isEmpty);
      await e.scan().drain<void>();
      expect((await e.alikeSummary()).groups, 0);
      final looks = await e.lookAtOwnPhotos().toList();
      expect(looks.first.done, 0);
      expect(looks.last.done, looks.last.total);

      final groups = await e.alikePhotos(limit: 1000);
      final blurred = await e.blurredPhotos(limit: 1000);
      final spare = groups.expand((g) => g.shots.skip(1)).toList();
      final summary = await e.alikeSummary();
      expect(groups.every((g) => g.shots.length > 1), isTrue);
      expect(summary.groups, groups.length);
      expect(summary.count, spare.length);
      expect((await e.blurredSummary()).count, blurred.length);
      for (final all in <List<OwnShot>>[
        blurred,
        groups.expand((g) => g.shots).toList(),
      ]) {
        expect(all.any((s) => s.finding.tickedInAdvance), isFalse);
        expect(all.any((s) => s.goesWithOthers), isTrue);
        expect(all.any((s) => !s.goesWithOthers), isTrue);
      }
    });

    test('leave when they are moved or kept', () async {
      final e = engine();
      await e.scan().drain<void>();
      await e.lookAtOwnPhotos().drain<void>();
      final groups = await e.alikePhotos();
      final blurred = await e.blurredPhotos();
      final pair = groups.firstWhere((g) => g.shots.length == 2);
      final moved = pair.shots.last.finding.item;
      final result = await e.moveToBin(<String>[moved.id]);
      expect(result.bytes, moved.bytes);
      expect((await e.alikeSummary()).groups, groups.length - 1);
      await e.keep(<String>[blurred.first.finding.item.id]);
      expect((await e.blurredSummary()).count, blurred.length - 1);
    });
  });

  group('videos', () {
    test('are listed largest first, and are on no shelf', () async {
      final e = engine();
      expect(await e.videos(), isEmpty);
      await e.scan().drain<void>();
      final steps = await e.scanVideos().toList();
      expect(steps.last.stage, ScanStage.done);
      expect(steps.last.done, steps.last.total);

      final all = await e.videos(limit: 1000);
      expect(all.every((f) => f.item.isVideo), isTrue);
      final sizes = all.map((f) => f.item.bytes).toList();
      expect(sizes, sizes.toList()..sort((a, b) => b.compareTo(a)));
      final summary = await e.videoSummary();
      expect(summary.count, all.length);
      expect(summary.tickedCount, all.where((f) => f.tickedInAdvance).length);
      for (final shelf in Shelf.values) {
        final items = await e.findings(shelf, limit: 10000);
        expect(items.where((f) => f.item.isVideo), isEmpty);
      }
    });

    test('only an extra copy is ticked', () async {
      final e = engine();
      await e.scanVideos().drain<void>();
      final all = await e.videos(limit: 1000);
      final ticked = all.where((f) => f.tickedInAdvance).toList();
      expect(ticked, isNotEmpty);
      for (final copy in ticked) {
        expect(copy.shelf, Shelf.copies);
        final best = all.singleWhere(
          (f) => f.copyGroup == copy.copyGroup && f.isBestCopy,
        );
        expect(best.item.bytes, copy.item.bytes);
      }
    });

    test('move to the same bin as images, and can be kept', () async {
      final e = engine();
      await e.scanVideos().drain<void>();
      final ticked =
          (await e.videos()).where((f) => f.tickedInAdvance).toList();
      final id = ticked.first.item.id;
      final moved = await e.moveToBin(<String>[id]);
      expect(moved.changedIds, <String>[id]);
      expect(moved.bytes, ticked.first.item.bytes);
      expect((await e.videos()).map((f) => f.item.id), isNot(contains(id)));
      await e.restoreFromBin(<String>[id]);
      await e.keep(<String>[id]);
      final kept = (await e.videos()).firstWhere((f) => f.item.id == id);
      expect(kept.tickedInAdvance, isFalse);
    });

    test('need their own yes', () async {
      final e = engine(access: PhotoAccess.notAsked);
      await e.requestAccess();
      expect(await e.videoAccess(), PhotoAccess.notAsked);
      expect((await e.scanVideos().toList()).single.stage, ScanStage.failed);
      expect(await e.requestVideoAccess(), PhotoAccess.full);
    });
  });
}
