import 'dart:typed_data';

import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';

/// A pretend phone that writes down which own photos the app asked for.
class MemoryPhone extends PretendGallery {
  MemoryPhone({this.own = 3, this.unreadable = const <String>{}})
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  /// How many own photos there are, up to three.
  final int own;

  /// The phone cannot open these.
  final Set<String> unreadable;

  /// What was left out, each time the app asked.
  final List<Set<String>> asked = <Set<String>>[];

  /// Set to act out a phone that takes its time.
  Future<void>? wait;

  bool broken = false;

  @override
  Future<MediaItem?> ownPhoto(
    DateTime day, {
    Set<String> without = const <String>{},
  }) async {
    asked.add(without.toSet());
    if (wait case final Future<void> wait) await wait;
    if (broken) throw Exception('no');
    final photo = await super.ownPhoto(day, without: without);
    if (photo == null) return null;
    return int.parse(photo.id.split('-').last) > own ? null : photo;
  }

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async =>
      unreadable.contains(id) ? null : super.thumbnail(id, size: size);
}
