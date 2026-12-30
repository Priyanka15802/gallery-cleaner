import 'package:contracts/contracts.dart';

import 'own_photo_store.dart';

/// Shots of one moment, the newest moment first. Never one that may be a paper,
/// or that the person has kept.
List<AlikeGroup> alikeGroups(List<OwnPhotoFacts> photos) {
  final groups = <String, List<OwnPhotoFacts>>{};
  for (final photo in photos) {
    final moment = photo.moment;
    if (moment == null || photo.isKept || photo.mayMatter) continue;
    (groups[moment] ??= <OwnPhotoFacts>[]).add(photo);
  }
  final moments =
      <List<OwnPhotoFacts>>[
        for (final shots in groups.values)
          if (shots.length > 1) shots..sort(_sharpestFirst),
      ]..sort((a, b) {
        final byTime = b.first.item.addedAt.compareTo(a.first.item.addedAt);
        return byTime != 0
            ? byTime
            : a.first.item.id.compareTo(b.first.item.id);
      });
  return <AlikeGroup>[
    for (final shots in moments)
      AlikeGroup(
        key: shots.first.moment!,
        shots: <OwnShot>[
          for (final photo in shots) _shot(photo, inGroup: true),
        ],
      ),
  ];
}

/// Blurred or dark photos that have no other shot beside them, the oldest first.
List<OwnShot> poorPhotos(List<OwnPhotoFacts> photos) {
  final beside = <String?, int>{};
  for (final photo in photos) {
    if (photo.isKept || photo.mayMatter) continue;
    beside[photo.moment] = (beside[photo.moment] ?? 0) + 1;
  }
  final poor =
      <OwnPhotoFacts>[
        for (final photo in photos)
          if (photo.poor != PoorPhoto.no &&
              !photo.isKept &&
              !photo.mayMatter &&
              (photo.moment == null || beside[photo.moment] == 1))
            photo,
      ]..sort((a, b) {
        final byTime = a.item.addedAt.compareTo(b.item.addedAt);
        return byTime != 0 ? byTime : a.item.id.compareTo(b.item.id);
      });
  return <OwnShot>[for (final photo in poor) _shot(photo, inGroup: false)];
}

int _sharpestFirst(OwnPhotoFacts a, OwnPhotoFacts b) {
  final sharper = b.sharpness.compareTo(a.sharpness);
  if (sharper != 0) return sharper;
  final larger = (b.item.width * b.item.height).compareTo(
    a.item.width * a.item.height,
  );
  if (larger != 0) return larger;
  final earlier = a.item.addedAt.compareTo(b.item.addedAt);
  return earlier != 0 ? earlier : a.item.id.compareTo(b.item.id);
}

/// On no shelf, and with a confidence of zero it is never ticked in advance.
OwnShot _shot(OwnPhotoFacts photo, {required bool inGroup}) => OwnShot(
  finding: Finding(
    item: photo.item,
    shelf: Shelf.notSure,
    confidence: 0,
    guards: <Guard>[
      Guard.takenWithCamera,
      if (photo.isFavourite) Guard.favourite,
      if (photo.hasPerson ?? false) Guard.faceInPhoto,
    ],
    copyGroup: inGroup ? photo.moment : null,
  ),
  goesWithOthers:
      !photo.isFavourite &&
      !photo.isLeftAlone &&
      // The only photo of somebody can be a blurred one. In a group the
      // sharpest one stays.
      (inGroup || photo.hasPerson == false),
);
