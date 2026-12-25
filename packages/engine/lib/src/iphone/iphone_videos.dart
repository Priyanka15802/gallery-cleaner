import 'dart:convert';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';

import '../gallery/gallery_reader.dart';
import '../gallery/photo_access.dart';
import '../messages.g.dart' show PhoneApi;
import '../videos/phone_videos.dart';
import 'iphone_gallery.dart';
import 'iphone_messages.g.dart';
import 'iphone_video_messages.g.dart';

/// The videos in an iPhone's photo library. They share one permission with the
/// photos.
final class IphoneVideos implements PhoneVideos {
  IphoneVideos(this._phone, this._photos, this._api, {this.pageSize = 50});

  final PhoneApi _phone;
  final IphoneApi _photos;
  final IphoneVideoApi _api;

  /// Small, because the size of each video is one more question.
  final int pageSize;

  static const int _lanes = 4;

  @override
  Future<PhotoAccess> access() async =>
      photoAccessFrom(await _phone.permissionFacts());

  @override
  Future<PhotoAccess> requestAccess() async =>
      photoAccessFrom(await _phone.requestPermission());

  @override
  Stream<List<GalleryImage>> pages() async* {
    final gallery = IphoneGallery(
      _phone,
      _photos,
      pageSize: pageSize,
      idsIn: _api.videoIds,
    );
    await for (final page in gallery.pages()) {
      final videos = List<GalleryImage?>.filled(page.length, null);
      var next = 0;
      Future<void> lane() async {
        while (next < page.length) {
          final at = next++;
          videos[at] = await _video(page[at]);
        }
      }

      await Future.wait(<Future<void>>[
        for (var i = 0; i < _lanes; i++) lane(),
      ]);
      yield videos.nonNulls.toList();
    }
  }

  Future<GalleryImage> _video(GalleryImage row) async {
    final item = row.item;
    // The list says the size from iOS 27 on.
    final bytes = item.bytes > 0
        ? item.bytes
        : await _api.videoBytes(item.id) ?? 0;
    // The iPhone's camera writes MOV files, and chat apps save MP4. A MOV that
    // someone else sent is then kept safe too, which does no harm.
    final isOwn =
        item.source == MediaSource.other &&
        row.name.toLowerCase().endsWith('.mov');
    return GalleryImage(
      folder: row.folder,
      name: row.name,
      changedAt: row.changedAt,
      isFavourite: row.isFavourite,
      isInOwnAlbum: row.isInOwnAlbum,
      item: MediaItem(
        id: item.id,
        source: isOwn ? MediaSource.camera : item.source,
        bytes: bytes,
        width: item.width,
        height: item.height,
        addedAt: item.addedAt,
        isVideo: true,
      ),
    );
  }

  @override
  Future<String?> contentKey(String id) async {
    final key = await _photos.contentKey(id);
    return key == null ? null : base64Encode(key);
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) =>
      _photos.thumbnail(id, size);
}
