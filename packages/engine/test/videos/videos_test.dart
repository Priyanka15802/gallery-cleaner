import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

const String camera = 'DCIM/Camera/';
const String other = 'Movies/';

FakeImage video({
  int bytes = 5000,
  String? content,
  String folder = whatsapp,
  int day = 1,
}) => FakeImage(
  isVideo: true,
  bytes: bytes,
  content: content,
  folder: folder,
  addedAt: DateTime(2026, 6, day),
);

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<List<String>> ids(RealEngine engine) async => [
    for (final f in await engine.videos()) f.item.id,
  ];
  Future<List<String>> ticked(RealEngine engine) async => [
    for (final f in await engine.videos())
      if (f.tickedInAdvance) f.item.id,
  ];

  test('lists every video with its source, the largest first', () async {
    final phone = phoneWith({
      1: video(bytes: 100),
      2: video(bytes: 900, folder: 'Telegram/Telegram Video/'),
      3: video(bytes: 500, folder: camera),
      4: FakeImage(bytes: 700),
      5: video(bytes: 800, folder: other),
    });
    final engine = phone.engine();
    final end = await engine.scanVideos().last;
    expect(end.stage, ScanStage.done);
    expect((end.done, end.total, end.foundCount), (4, 4, 0));

    final all = await engine.videos();
    expect(all.map((f) => f.item.id), ['2', '5', '3', '1']);
    expect(all.map((f) => f.item.source), [
      MediaSource.telegram,
      MediaSource.other,
      MediaSource.camera,
      MediaSource.whatsapp,
    ]);
    expect(all.every((f) => f.item.isVideo), isTrue);
    expect(all[2].shelf, Shelf.protected);
    expect(all[2].guards, [Guard.takenWithCamera]);
    expect(all.first.shelf, Shelf.notSure);
    expect(await ticked(engine), isEmpty);
    expect(phone.hashed, isEmpty, reason: 'no two have the same size');
    expect(
      [for (final f in await engine.videos(offset: 1, limit: 2)) f.item.id],
      ['5', '3'],
    );
    final summary = await engine.videoSummary();
    expect((summary.count, summary.bytes), (4, 2300));
    expect(await engine.shelves(), isEmpty, reason: 'videos are on no shelf');
  });

  test('ticks the newer of two equal files, and only equal files', () async {
    final phone = phoneWith({
      1: video(content: 'dance', day: 3),
      2: video(content: 'dance', day: 2),
      3: video(content: 'speech'),
      4: video(bytes: 0, content: 'dance'),
    });
    final engine = phone.engine();
    final end = await engine.scanVideos().last;
    expect((end.foundCount, end.foundBytes), (1, 5000));
    expect(await ticked(engine), ['1']);
    final all = {for (final f in await engine.videos()) f.item.id: f};
    expect(all['1']!.copyGroup, all['2']!.copyGroup);
    expect(all['1']!.reasons, [Reason.receivedOnChat, Reason.sameImageAgain]);
    expect(all['2']!.isBestCopy, isTrue);
    expect(all['3']!.copyGroup, isNull);
    expect(phone.hashed, isNot(contains(4)), reason: 'its size is not known');
  });

  test('never ticks the person\'s own videos, favourites or kept', () async {
    final phone = phoneWith({
      1: video(content: 'trip', folder: camera),
      2: video(content: 'trip', folder: camera),
      3: video(content: 'trip'),
      4: video(bytes: 70, content: 'song', day: 9)..isFavourite = true,
      5: video(bytes: 70, content: 'song'),
      6: video(bytes: 60, content: 'joke', day: 9),
      7: video(bytes: 60, content: 'joke'),
    });
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    expect(phone.hashed, isNot(contains(anyOf(1, 2))));
    expect(await ticked(engine), ['5', '6'], reason: 'the favourite stays');
    await engine.keep(['6']);
    expect(await ticked(engine), ['5', '7']);
    expect(await ticked(phone.engine()), ['5', '7']);
  });

  test('goes on where it stopped, and reads a changed file again', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 4; id++) id: video(content: 'same', day: id),
    });
    final engine = phone.engine();
    phone.videos.beforeComparing = (_) async {
      if (phone.hashed.length == 3) await engine.cancelScan();
    };
    final end = await engine.scanVideos().last;
    expect(end.stage, ScanStage.cancelled);
    expect((end.done, end.total), (2, 4));

    phone.videos.beforeComparing = null;
    phone.hashed.clear();
    final later = phone.engine();
    expect((await later.scanVideos().last).foundCount, 3);
    expect(phone.hashed, hasLength(2));

    phone.hashed.clear();
    phone.images[2]!.changedAt = 99;
    await later.scanVideos().drain<void>();
    expect(phone.hashed, [2]);
  });

  test('moves, comes back and is deleted like an image', () async {
    final phone = phoneWith({
      1: video(content: 'dance', day: 1),
      2: video(content: 'dance', day: 2),
      3: FakeImage(bytes: 30),
    });
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    // The best one goes. The one that is left is no longer a copy.
    expect((await engine.moveToBin(['1', '3'])).changedIds, ['1', '3']);
    expect(await ids(engine), ['2']);
    expect(await ticked(engine), isEmpty);
    await engine.scanVideos().drain<void>();
    expect((await engine.restoreFromBin(['1'])).changedIds, ['1']);
    expect(await ticked(engine), ['2']);

    await engine.moveToBin(['2']);
    expect((await engine.emptyBin()).changedIds, unorderedEquals(['2', '3']));
    expect(await ids(engine), ['1']);
  });

  test('is not ticked again once it was brought back', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 3; id++) id: video(content: 'dance', day: id),
    });
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    expect(await ticked(engine), unorderedEquals(['2', '3']));
    await engine.moveToBin(['2']);
    await engine.restoreFromBin(['2']);
    await engine.scanVideos().drain<void>();
    expect(await ids(engine), hasLength(3));
    expect(await ticked(engine), ['3']);
  });

  test('a video in the bin is not forgotten when its access goes', () async {
    final phone = phoneWith({1: video(), 2: video(bytes: 7)});
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    await engine.moveToBin(['1']);
    phone.videos.granted = false;
    final hidden = phone.images.remove(1)!;
    expect((await engine.binState()).count, 1);
    phone.videos.granted = true;
    phone.images[1] = hidden;
    expect((await engine.restoreFromBin(['1'])).changedIds, ['1']);
  });

  test('needs its own yes', () async {
    final phone = phoneWith({1: video()});
    phone.videos.granted = false;
    final engine = phone.engine();
    expect(await engine.access(), PhotoAccess.full);
    expect(await engine.videoAccess(), PhotoAccess.notAsked);
    expect((await engine.scanVideos().toList()).single.stage, ScanStage.failed);
    expect(await engine.requestVideoAccess(), PhotoAccess.full);
    expect((await engine.scanVideos().last).total, 1);
  });

  test('erasing the app\'s data forgets the videos', () async {
    final phone = phoneWith({1: video()});
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    await engine.wipeAppData();
    expect(await engine.videos(), isEmpty);
    expect(phone.images, contains(1));
  });

  test('a new list of videos does not make images be read again', () async {
    final phone = phoneWith({1: FakeImage(words: 'Good Morning'), 2: video()});
    final engine = phone.engine();
    await engine.scan().drain<void>();
    await engine.scanVideos().drain<void>();
    await engine.scan().drain<void>();
    expect(phone.opened, [1]);
  });

  test('on an iPhone it says that it is not built yet', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(
      () => RealEngine(phone: FakePhone({})).videoAccess(),
      throwsUnimplementedError,
    );
  });
}
