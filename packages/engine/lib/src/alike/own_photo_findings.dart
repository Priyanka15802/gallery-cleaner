import 'package:contracts/contracts.dart';

import 'moment_print.dart';
import 'moment_taken.dart';
import 'own_photo_store.dart';

/// Shots of one moment, the newest moment first. Never one that may be a paper,
/// or that the person has kept.
List<AlikeGroup> alikeGroups(List<OwnPhotoFacts> photos) {
  final groups = <String, List<OwnPhotoFacts>>{};
  for (final photo in photos) {
    final moment = photo.moment;
    if (moment == null || photo.taken == null) continue;
    if (photo.isKept || photo.mayMatter) continue;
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
          for (final photo in shots) _shot(photo, first: shots.first),
        ],
      ),
  ];
}

/// Blurred or dark photos that never had another shot beside them, the oldest
/// first. The last one of a moment is not among them, wherever the others went:
/// it is the one that we said we would keep, and nothing else is left of it.
///
/// Our notes of that are gone after the person has erased them or installed the
/// app again. So none goes with the others while a photo of the same minute is
/// in the phone's bin. [inBin] says when those were taken. It is null when the
/// phone did not say, and then nothing goes with the others.
List<OwnShot> poorPhotos(
  List<OwnPhotoFacts> photos, {
  Iterable<MomentTaken>? inBin = const <MomentTaken>[],
}) {
  final poor =
      <OwnPhotoFacts>[
        for (final photo in photos)
          if (photo.poor != PoorPhoto.no &&
              !photo.isKept &&
              !photo.mayMatter &&
              photo.moment == null)
            photo,
      ]..sort((a, b) {
        final byTime = a.item.addedAt.compareTo(b.item.addedAt);
        return byTime != 0 ? byTime : a.item.id.compareTo(b.item.id);
      });
  bool mayBeLast(OwnPhotoFacts photo) {
    final taken = photo.taken;
    if (inBin == null) return true;
    return taken != null &&
        inBin.any(
          (other) =>
              other.clock == taken.clock &&
              other.at.difference(taken.at).abs() <= oneMoment,
        );
  }

  return <OwnShot>[
    for (final photo in poor) _shot(photo, mayBeLast: mayBeLast(photo)),
  ];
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
/// [first] is the shot of its moment that we would keep.
OwnShot _shot(
  OwnPhotoFacts photo, {
  OwnPhotoFacts? first,
  bool mayBeLast = false,
}) => OwnShot(
  finding: Finding(
    item: photo.item,
    shelf: Shelf.notSure,
    confidence: 0,
    guards: <Guard>[
      Guard.takenWithCamera,
      if (photo.isFavourite) Guard.favourite,
      if (photo.hasPerson ?? false) Guard.faceInPhoto,
    ],
    copyGroup: first == null ? null : photo.moment,
  ),
  goesWithOthers:
      !photo.isFavourite &&
      !photo.isLeftAlone &&
      !mayBeLast &&
      // The only photo of somebody can be a blurred one. In a group the
      // sharpest one stays, but somebody may stand at an edge that is not on it.
      (first == null ? photo.hasPerson == false : _showsNoMore(photo, first)),
);

bool _showsNoMore(OwnPhotoFacts photo, OwnPhotoFacts first) =>
    switch ((photo.frame, first.frame)) {
      (final own?, final kept?) => isWithin(own, kept),
      _ => false,
    };
