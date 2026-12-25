import 'dart:convert';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';

import '../gallery/gallery_reader.dart';
import '../gallery/media_source.dart';
import '../gallery/photo_access.dart';
import '../messages.g.dart' show PermissionFacts;
import 'video_messages.g.dart';

/// The phone's side of videos.
abstract interface class PhoneVideos {
  Future<PhotoAccess> access();

  Future<PhotoAccess> requestAccess();

  /// Every video, a page at a time. Fails without permission, because an empty
  /// answer would look like a phone without videos.
  Stream<List<GalleryImage>> pages();

  /// Equal only for files with equal bytes. Null when it cannot be read.
  Future<String?> contentKey(String id);

  /// JPEG or PNG. Null when the video is gone.
  Future<Uint8List?> thumbnail(String id, int size);
}

final class AndroidVideos implements PhoneVideos {
  AndroidVideos([VideoPhoneApi? api, this.pageSize = 500])
    : _api = api ?? VideoPhoneApi();

  final VideoPhoneApi _api;
  final int pageSize;

  @override
  Future<PhotoAccess> access() async => _answer(await _api.permissionFacts());

  @override
  Future<PhotoAccess> requestAccess() async =>
      _answer(await _api.requestPermission());

  static PhotoAccess _answer(VideoPermissionFacts facts) => photoAccessFrom(
    PermissionFacts(
      all: facts.all,
      selected: facts.selected,
      asked: facts.asked,
      refused: facts.refused,
      wouldExplain: facts.wouldExplain,
    ),
  );

  Future<void> _checkAccess() async {
    final access = await this.access();
    if (access != PhotoAccess.full && access != PhotoAccess.selectedOnly) {
      throw StateError('Videos cannot be read: access is ${access.name}.');
    }
  }

  @override
  Stream<List<GalleryImage>> pages() async* {
    await _checkAccess();
    int? before;
    while (true) {
      final rows = await _api.list(before, pageSize);
      if (rows.isNotEmpty) yield rows.map(_video).toList();
      if (rows.length < pageSize) {
        // The list also ends early when the permission is taken away meanwhile.
        await _checkAccess();
        return;
      }
      before = rows.last.id;
    }
  }

  @override
  Future<String?> contentKey(String id) async {
    final key = await _api.contentKey(int.parse(id));
    return key == null ? null : base64Encode(key);
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async {
    final number = int.tryParse(id);
    return number == null ? null : _api.thumbnail(number, size);
  }

  static GalleryImage _video(VideoRow row) => GalleryImage(
    folder: row.folder,
    name: row.name,
    changedAt: _time(row.changedAtSeconds),
    isFavourite: row.isFavourite,
    isInOwnAlbum: isInOwnFolder(folder: row.folder, name: row.name),
    item: MediaItem(
      id: '${row.id}',
      source: mediaSourceOf(folder: row.folder, name: row.name),
      bytes: row.bytes,
      width: row.width,
      height: row.height,
      addedAt: _time(row.addedAtSeconds),
      isVideo: true,
    ),
  );

  static DateTime _time(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}
