import 'package:contracts/contracts.dart';

import '../messages.g.dart';
import 'media_source.dart';
import 'photo_access.dart';

/// An image with what the engine knows beyond the contract. The folder and the
/// name stay inside the engine.
final class GalleryImage {
  const GalleryImage({
    required this.item,
    required this.folder,
    required this.name,
    required this.changedAt,
    required this.isFavourite,
    this.isInOwnAlbum = false,
  });

  final MediaItem item;
  final String folder;
  final String name;

  /// When the file itself last changed.
  final DateTime changedAt;
  final bool isFavourite;

  /// The person filed it in an album or a folder that they made.
  final bool isInOwnAlbum;
}

/// The phone's images, a page at a time and the newest first.
abstract interface class Gallery {
  /// Fails without permission: the phone would answer with an empty list, and
  /// that would look like an empty gallery.
  Stream<List<GalleryImage>> pages();
}

/// Throws unless the person lets us see at least some photos.
Future<void> checkAccess(PhoneApi phone) async {
  final access = photoAccessFrom(await phone.permissionFacts());
  if (access != PhotoAccess.full && access != PhotoAccess.selectedOnly) {
    throw StateError('The gallery cannot be read: access is ${access.name}.');
  }
}

/// The gallery of an Android phone.
class GalleryReader implements Gallery {
  GalleryReader(this._phone, {this.pageSize = 500});

  final PhoneApi _phone;
  final int pageSize;

  /// Asks the phone for the next page only when the listener is ready for it.
  @override
  Stream<List<GalleryImage>> pages() async* {
    await checkAccess(_phone);
    int? before;
    while (true) {
      final rows = await _phone.listImages(before, pageSize);
      if (rows.isNotEmpty) yield rows.map(_image).toList();
      if (rows.length < pageSize) {
        // The list also ends early when the permission is taken away meanwhile.
        await checkAccess(_phone);
        return;
      }
      before = rows.last.id;
    }
  }

  static GalleryImage _image(GalleryRow row) => GalleryImage(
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
    ),
  );

  static DateTime _time(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}
