import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/iphone/iphone_bin.dart';
import 'package:engine/src/iphone/iphone_gallery.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/iphone/iphone_video_messages.g.dart';
import 'package:engine/src/iphone/iphone_videos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_iphone.dart';
import '../scan/fake_phone.dart';

class _Videos extends IphoneVideoApi {
  _Videos(this.photos, this.sizes);

  final FakePhotos photos;

  /// Without an entry, the video is only in iCloud.
  final Map<String, int> sizes;
  final List<String> asked = <String>[];

  @override
  Future<List<String>> videoIds(String? albumId) => photos.imageIds(albumId);

  @override
  Future<int?> videoBytes(String id) async {
    asked.add(id);
    return sizes[id];
  }
}

PhotoFile _file(int content) => PhotoFile(
  bytes: 1,
  contentKey: Uint8List.fromList([content]),
  cameraMake: null,
  cameraModel: null,
  hasExposure: false,
);

void main() {
  sqfliteFfiInit();
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('iphone'));
  tearDown(() => folder.deleteSync(recursive: true));

  RealEngine engineOn(FakePhotos photos, _Videos videos) {
    final phone = FakeIphone(folder: folder.path);
    return RealEngine(
      later: FakeLater(),
      phone: phone,
      gallery: IphoneGallery(phone, photos),
      bin: IphoneBin(photos),
      videos: IphoneVideos(phone, photos, videos, pageSize: 2),
      databases: databaseFactoryFfiNoIsolate,
      loadRules: () async => readRuleBook(),
    );
  }

  test('lists videos with source and size, the largest first', () async {
    final photos = FakePhotos(
      [
        photo('chat', name: 'A1.MP4', bytes: null),
        photo('sent mov', name: 'A2.MOV', bytes: null),
        photo('own', name: 'IMG_7.MOV', bytes: null),
        photo('slow', name: 'IMG_8.MP4', bytes: null, hasCameraExtras: true),
        photo('cloud', name: 'A3.MP4', bytes: null),
        photo('new phone', name: 'A4.MP4', bytes: 900),
      ],
      albumsByTitle: {
        'WhatsApp': ['chat', 'sent mov'],
      },
    );
    final videos = _Videos(photos, {
      'chat': 50,
      'sent mov': 60,
      'own': 70,
      'slow': 80,
    });
    final engine = engineOn(photos, videos);
    expect(await engine.videoAccess(), PhotoAccess.full);
    expect((await engine.scanVideos().last).stage, ScanStage.done);

    final all = await engine.videos();
    expect(
      [for (final f in all) (f.item.id, f.item.source.name, f.item.bytes)],
      [
        ('new phone', 'other', 900),
        ('slow', 'camera', 80),
        ('own', 'camera', 70),
        ('sent mov', 'whatsapp', 60),
        ('chat', 'whatsapp', 50),
        ('cloud', 'other', 0),
      ],
    );
    expect(all.every((f) => f.item.isVideo), isTrue);
    expect(videos.asked, isNot(contains('new phone')));
  });

  test('ticks an extra copy, which goes to Recently Deleted', () async {
    final photos = FakePhotos([
      photo('new', name: 'B.MP4', bytes: null, taken: 200),
      photo('old', name: 'A.MP4', bytes: null),
      photo('other', name: 'C.MP4', bytes: null),
    ]);
    photos.readings['new'] = reading('', file: _file(1));
    photos.readings['old'] = reading('', file: _file(1));
    photos.readings['other'] = reading('', file: _file(2));
    final videos = _Videos(photos, {'new': 50, 'old': 50, 'other': 50});
    final engine = engineOn(photos, videos);
    await engine.scanVideos().drain<void>();
    final ticked = (await engine.videos()).where((f) => f.tickedInAdvance);
    expect(ticked.map((f) => f.item.id), ['new']);

    final moved = await engine.moveToBin(['new']);
    expect(moved.changedIds, ['new']);
    expect(moved.bytes, 50);
    expect(await engine.videos(), hasLength(2));
    final bin = await engine.binState();
    expect((bin.count, bin.canRestoreInApp), (1, false));
  });

  test('keeps the copy in an album that the person made', () async {
    final photos = FakePhotos(
      [
        photo('filed', name: 'B.MP4', bytes: null, taken: 200),
        photo('chat', name: 'A.MP4', bytes: null),
      ],
      albumsByTitle: {
        'WhatsApp': ['chat', 'filed'],
        'Wedding': ['filed'],
      },
    );
    photos.readings['filed'] = reading('', file: _file(1));
    photos.readings['chat'] = reading('', file: _file(1));
    final videos = _Videos(photos, {'filed': 50, 'chat': 50});
    final engine = engineOn(photos, videos);
    await engine.scanVideos().drain<void>();
    final all = {for (final f in await engine.videos()) f.item.id: f};
    expect(all['filed']!.guards, [Guard.keptByUser]);
    expect(all['filed']!.tickedInAdvance, isFalse);
    expect(all['chat']!.tickedInAdvance, isTrue);
  });
}
