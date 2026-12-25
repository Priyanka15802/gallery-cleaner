import 'package:contracts/contracts.dart';

import '../gallery/gallery_reader.dart';
import '../gallery/media_source.dart';
import '../messages.g.dart' show PhoneApi;
import 'iphone_messages.g.dart';

/// The photo library of an iPhone.
///
/// There are no folders here. An image came from a chat only if the chat app
/// put it in its own album, as WhatsApp does when it saves to Photos.
class IphoneGallery implements Gallery {
  IphoneGallery(
    this._phone,
    this._photos, {
    this.pageSize = 500,
    Future<List<String>> Function(String? albumId)? idsIn,
  }) : _idsIn = idsIn ?? _photos.imageIds;

  final PhoneApi _phone;
  final IphoneApi _photos;
  final int pageSize;

  /// Lists the ids in one album, or all of them.
  final Future<List<String>> Function(String? albumId) _idsIn;

  @override
  Stream<List<GalleryImage>> pages() async* {
    await checkAccess(_phone);
    final albums = await _appAlbums();
    final ids = await _idsIn(null);
    for (var at = 0; at < ids.length; at += pageSize) {
      final part = ids.skip(at).take(pageSize).toList();
      final rows = <String, PhotoRow>{
        for (final row in await _photos.images(part)) row.id: row,
      };
      yield <GalleryImage>[
        // Some may have been deleted since the ids were asked for.
        for (final id in part)
          if (rows[id] case final row?) _image(row, albums[id]),
      ];
    }
    // Without permission the lists above are empty, and no error says so.
    await checkAccess(_phone);
  }

  /// Which app's album each image is in, by its title.
  Future<Map<String, String>> _appAlbums() async {
    final albumOf = <String, String>{};
    for (final album in await _photos.albums()) {
      if (_appOf(album.title) == null) continue;
      for (final id in await _idsIn(album.id)) {
        albumOf[id] = album.title;
      }
    }
    return albumOf;
  }

  /// Null for an album that no app we know makes.
  static MediaSource? _appOf(String title) {
    // A slash would read as a folder in a folder.
    final source = mediaSourceOf(folder: title.replaceAll('/', ' '), name: '');
    return switch (source) {
      MediaSource.whatsapp ||
      MediaSource.whatsappBusiness ||
      MediaSource.telegram ||
      MediaSource.instagram => source,
      _ => null,
    };
  }

  static GalleryImage _image(PhotoRow row, String? album) => GalleryImage(
    folder: album ?? '',
    name: row.name ?? '',
    changedAt: _time(row.changedAtSeconds),
    isFavourite: row.isFavourite,
    item: MediaItem(
      id: row.id,
      source: _sourceOf(row, album),
      bytes: row.bytes ?? 0,
      width: row.width,
      height: row.height,
      addedAt: _time(row.takenAtSeconds),
    ),
  );

  static MediaSource _sourceOf(PhotoRow row, String? album) {
    // First, because a screenshot can be a live or bright one too.
    if (row.isScreenshot) return MediaSource.screenshot;
    if (row.hasCameraExtras) return MediaSource.camera;
    return (album == null ? null : _appOf(album)) ??
        mediaSourceOf(folder: '', name: row.name ?? '');
  }

  static DateTime _time(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}
