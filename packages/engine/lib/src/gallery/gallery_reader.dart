import 'dart:math';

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

/// The name and the time of change of those images that an earlier search saw.
typedef KnownImages =
    Future<Map<String, ({String name, DateTime changedAt})>> Function(
      List<String> ids,
    );

/// The phone's images, a page at a time and the newest first.
abstract interface class Gallery {
  /// Fails without permission: the phone would answer with an empty list, and
  /// that would look like an empty gallery. With [known] a phone that is slow to
  /// say names need not say them again.
  Stream<List<GalleryImage>> pages({KnownImages? known});
}

/// Throws unless the person lets us see at least some photos.
Future<void> checkAccess(PhoneApi phone) async {
  final access = photoAccessFrom(await phone.permissionFacts());
  if (access != PhotoAccess.full && access != PhotoAccess.selectedOnly) {
    throw StateError('The gallery cannot be read: access is ${access.name}.');
  }
}

/// How many images to ask for next when so many are listed. The first pages are
/// small, so that a slow phone has something to show at once.
int nextPageSize(int listed, int most) => min(most, listed < 50 ? 50 : listed);

/// The gallery of an Android phone.
class GalleryReader implements Gallery {
  GalleryReader(
    this._phone, {
    this.pageSize = 500,
    this.emptyWaits = const <Duration>[
      Duration(milliseconds: 500),
      Duration(seconds: 1),
      Duration(milliseconds: 1500),
    ],
  });

  final PhoneApi _phone;
  final int pageSize;

  /// Seen once on Android 11: right after the person allowed photos, the phone
  /// listed none of the 163 it had. So an empty list is asked for again after
  /// each of these, and believed only then.
  final List<Duration> emptyWaits;

  /// Asks the phone for the next page only when the listener is ready for it.
  @override
  Stream<List<GalleryImage>> pages({KnownImages? known}) async* {
    await checkAccess(_phone);
    int? before;
    var doubts = 0;
    var listed = 0;
    while (true) {
      final size = nextPageSize(listed, pageSize);
      final rows = await _phone.listImages(before, size);
      if (rows.isEmpty && before == null && doubts < emptyWaits.length) {
        await checkAccess(_phone);
        await Future<void>.delayed(emptyWaits[doubts++]);
        continue;
      }
      if (rows.isNotEmpty) yield rows.map(_image).toList();
      listed += rows.length;
      if (rows.length < size) {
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
