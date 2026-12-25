import 'package:contracts/contracts.dart';

import 'image_fingerprint.dart';

/// One image that is on the phone more than once.
final class RepeatGroup {
  const RepeatGroup({
    required this.best,
    this.exactCopies = const <MediaItem>[],
    this.nearCopies = const <MediaItem>[],
  });

  /// The copy we keep.
  final MediaItem best;

  /// Byte for byte the same file as [best].
  final List<MediaItem> exactCopies;

  /// The same picture as [best], resized or compressed again. Two photos taken
  /// a moment apart can also land here, so treat these with more care.
  final List<MediaItem> nearCopies;

  /// For `Finding.copyGroup`.
  String get id => best.id;
}

/// Reads something about an item from the phone. Null when it cannot be read,
/// for example because the item was deleted during the scan. An item that
/// cannot be read is never called a copy.
typedef ReadItem<T> = Future<T?> Function(MediaItem item);

/// Finds every image that is on the phone more than once.
///
/// [contentKey] must be equal only for files with equal bytes, such as a
/// SHA-256 of the file. It is asked for only when two files have the same size.
///
/// Photos from the camera are left out completely. [cameraPhotoIds] names the
/// ones that are known from their camera details and not from their source.
Future<List<RepeatGroup>> findRepeats(
  Iterable<MediaItem> items, {
  required ReadItem<Object> contentKey,
  required ReadItem<ImageFingerprint> fingerprint,
  Set<String> cameraPhotoIds = const <String>{},
}) async {
  final exact = await groupExactCopies(
    items.where(
      (item) =>
          item.source != MediaSource.camera &&
          !cameraPhotoIds.contains(item.id),
    ),
    contentKey: contentKey,
  );
  final fingerprints = <String, ImageFingerprint>{};
  for (final group in exact) {
    if (group.best.isVideo) continue;
    final print = await fingerprint(group.best);
    if (print != null) fingerprints[group.best.id] = print;
  }
  return joinNearCopies(
    exact,
    fingerprints,
  ).where((g) => g.exactCopies.isNotEmpty || g.nearCopies.isNotEmpty).toList();
}

/// Same size first, then the same content. Every item comes back in exactly one
/// group, alone when it has no copy.
Future<List<RepeatGroup>> groupExactCopies(
  Iterable<MediaItem> items, {
  required ReadItem<Object> contentKey,
}) async {
  final bySize = <int, List<MediaItem>>{};
  for (final item in items) {
    bySize.putIfAbsent(item.bytes, () => <MediaItem>[]).add(item);
  }

  final groups = <RepeatGroup>[];
  for (final MapEntry(key: bytes, value: sameSize) in bySize.entries) {
    // The phone reports a size of 0 when it does not know the size.
    if (sameSize.length == 1 || bytes <= 0) {
      groups.addAll(sameSize.map((item) => RepeatGroup(best: item)));
      continue;
    }
    final byContent = <Object, List<MediaItem>>{};
    for (final item in sameSize) {
      final key = await contentKey(item);
      if (key == null) {
        groups.add(RepeatGroup(best: item));
      } else {
        byContent.putIfAbsent(key, () => <MediaItem>[]).add(item);
      }
    }
    for (final copies in byContent.values) {
      copies.sort(compareForKeeping);
      groups.add(
        RepeatGroup(best: copies.first, exactCopies: copies.sublist(1)),
      );
    }
  }
  return groups;
}

/// Joins groups whose best copies look the same. [fingerprints] is by item id;
/// a group without one stays as it is.
///
/// Every near-copy is compared with the copy that is kept, never with another
/// near-copy. Otherwise a chain of small changes could join two images that
/// look different.
List<RepeatGroup> joinNearCopies(
  Iterable<RepeatGroup> groups,
  Map<String, ImageFingerprint> fingerprints,
) {
  final ordered = groups.toList()
    ..sort((a, b) => compareForKeeping(a.best, b.best));
  final joined = <_Joining>[];
  final index = _HashIndex();
  for (final group in ordered) {
    final print = fingerprints[group.best.id];
    final match = print == null ? null : index.closest(print);
    if (match != null) {
      match.nearCopies
        ..add(group.best)
        ..addAll(group.exactCopies)
        ..addAll(group.nearCopies);
      continue;
    }
    final kept = _Joining(group, print);
    joined.add(kept);
    if (print != null) index.add(print.hash, kept);
  }
  return <RepeatGroup>[
    for (final kept in joined)
      RepeatGroup(
        best: kept.group.best,
        exactCopies: kept.group.exactCopies,
        nearCopies: kept.nearCopies,
      ),
  ];
}

/// The ids whose hash is close to that of another id. Only these can be
/// near-copies, so only their colours need to be in memory. With 50,000 images
/// all the colours together would take about 90 MB.
///
/// Two hashes that differ in at most 7 bits have a quarter that differs in at
/// most one. So each quarter is looked up as it is, and with each of its 16
/// bits changed.
List<String> idsWithSimilarHash(Map<String, int> hashes) {
  final ids = hashes.keys.toList();
  final values = hashes.values.toList();
  final isSimilar = List<bool>.filled(ids.length, false);
  final byQuarter = <int, List<int>>{};
  for (var i = 0; i < ids.length; i++) {
    final hash = values[i];
    for (var place = 0; place < 4; place++) {
      final quarter = place << 16 | (hash >>> (place * 16)) & 0xffff;
      for (var bit = -1; bit < 16; bit++) {
        final near = byQuarter[bit < 0 ? quarter : quarter ^ (1 << bit)];
        if (near == null) continue;
        for (final other in near) {
          if (isSimilar[i] && isSimilar[other]) continue;
          if (ImageFingerprint.hashDistance(hash, values[other]) <=
              ImageFingerprint.maxHashDistance) {
            isSimilar[i] = isSimilar[other] = true;
          }
        }
      }
      (byQuarter[quarter] ??= <int>[]).add(i);
    }
  }
  return <String>[
    for (var i = 0; i < ids.length; i++)
      if (isSimilar[i]) ids[i],
  ];
}

/// Puts the copy to keep first: the largest, then the oldest.
int compareForKeeping(MediaItem a, MediaItem b) {
  final pixels = (b.width * b.height).compareTo(a.width * a.height);
  if (pixels != 0) return pixels;
  final bytes = b.bytes.compareTo(a.bytes);
  if (bytes != 0) return bytes;
  final age = a.addedAt.compareTo(b.addedAt);
  if (age != 0) return age;
  return a.id.compareTo(b.id);
}

final class _Joining {
  _Joining(this.group, this.print)
    : nearCopies = <MediaItem>[...group.nearCopies];

  final RepeatGroup group;
  final ImageFingerprint? print;
  final List<MediaItem> nearCopies;
}

/// Finds similar hashes without comparing every pair. Two hashes that differ in
/// at most 7 bits have at least one of their 8 bytes in common, so only those
/// that share a byte in the same place are compared.
final class _HashIndex {
  final List<List<_Joining>> _byByte = List<List<_Joining>>.generate(
    8 * 256,
    (_) => <_Joining>[],
  );

  static int _slot(int hash, int place) =>
      place * 256 + ((hash >>> (place * 8)) & 0xff);

  void add(int hash, _Joining kept) {
    for (var place = 0; place < 8; place++) {
      _byByte[_slot(hash, place)].add(kept);
    }
  }

  _Joining? closest(ImageFingerprint print) {
    _Joining? best;
    var bestDistance = ImageFingerprint.maxHashDistance + 1;
    for (var place = 0; place < 8; place++) {
      for (final kept in _byByte[_slot(print.hash, place)]) {
        final other = kept.print!;
        final distance = ImageFingerprint.hashDistance(print.hash, other.hash);
        if (distance < bestDistance && print.looksLike(other)) {
          best = kept;
          bestDistance = distance;
        }
      }
    }
    return best;
  }
}
