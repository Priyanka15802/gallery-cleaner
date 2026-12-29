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

  static const Duration _forNotes = Duration(milliseconds: 100);

  /// Lists the ids in one album, or all of them.
  final Future<List<String>> Function(String? albumId) _idsIn;

  @override
  Stream<List<GalleryImage>> pages({KnownImages? known}) async* {
    await checkAccess(_phone);
    final (:appOf, :own) = await _albums();
    final ids = await _idsIn(null);
    var at = 0;
    while (at < ids.length) {
      final part = ids.skip(at).take(nextPageSize(at, pageSize)).toList();
      final asked = known?.call(part) ?? Future.value(const {});
      // The first few do not wait long for our notes. The phone then says their
      // names again.
      final seen = await (at > 0
          ? asked
          : asked.timeout(_forNotes, onTimeout: () => const {}));
      final changes = <String, int>{
        for (final MapEntry(key: id, value: image) in seen.entries)
          id: image.changedAt.millisecondsSinceEpoch ~/ 1000,
      };
      final rows = <String, PhotoRow>{
        for (final row in await _photos.images(part, changes)) row.id: row,
      };
      yield <GalleryImage>[
        // Some may have been deleted since the ids were asked for.
        for (final id in part)
          if (rows[id] case final row?)
            _image(
              row,
              row.isUnchanged ? seen[id]!.name : row.name ?? '',
              appOf[id],
              own.contains(id),
            ),
      ];
      at += part.length;
    }
    // Without permission the lists above are empty, and no error says so.
    await checkAccess(_phone);
  }

  /// Which app's album each image is in, by its title, and which images are in
  /// an album that the person made. An image can be in both.
  Future<({Map<String, String> appOf, Set<String> own})> _albums() async {
    final appOf = <String, String>{};
    final own = <String>{};
    for (final album in await _photos.albums()) {
      if (_appOf(album.title) != null) {
        for (final id in await _idsIn(album.id)) {
          appOf[id] = album.title;
        }
      } else if (isOwnAlbum(album.title)) {
        own.addAll(await _idsIn(album.id));
      }
    }
    return (appOf: appOf, own: own);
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

  static GalleryImage _image(
    PhotoRow row,
    String name,
    String? album,
    bool isInOwnAlbum,
  ) => GalleryImage(
    folder: album ?? '',
    name: name,
    changedAt: _time(row.changedAtSeconds),
    isFavourite: row.isFavourite,
    isInOwnAlbum: isInOwnAlbum,
    item: MediaItem(
      id: row.id,
      source: _sourceOf(row, name, album),
      bytes: row.bytes ?? 0,
      width: row.width,
      height: row.height,
      addedAt: _time(row.takenAtSeconds),
    ),
  );

  static MediaSource _sourceOf(PhotoRow row, String name, String? album) {
    // First, because a screenshot can be a live or bright one too.
    if (row.isScreenshot) return MediaSource.screenshot;
    if (row.hasCameraExtras) return MediaSource.camera;
    return (album == null ? null : _appOf(album)) ??
        mediaSourceOf(folder: '', name: name);
  }

  static DateTime _time(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}
