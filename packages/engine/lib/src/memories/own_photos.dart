import 'dart:math';

import 'package:contracts/contracts.dart';

import '../gallery/media_source.dart';

/// A photo from the camera, as the search has listed it.
typedef CameraPhoto = ({MediaItem item, String name});

/// This many days before or after the same date still count.
const int daysAround = 3;

/// The day on which an Android phone's camera took a photo, or null when it is
/// not sure. After a move to a new phone [addedAt] is the time of the move. The
/// name still says the right day, and so mostly does the file's own time.
DateTime? dayTaken({
  required String name,
  required DateTime addedAt,
  required DateTime changedAt,
  required bool isCrowded,
}) {
  final added = _dayOf(addedAt);
  final named = dayInName(name);
  if (named != null) {
    // The one day is for a phone that has crossed a time zone.
    final latest = DateTime(added.year, added.month, added.day + 1);
    return named.isAfter(latest) ? null : named;
  }
  return isCrowded || _dayOf(changedAt) != added ? null : added;
}

/// Whether [taken] is within [daysAround] days of [day]'s date in an earlier
/// year. Early in January, the last days of December belong to the year before.
bool isThisWeekInAnEarlierYear(DateTime taken, DateTime day) {
  if (taken.year >= day.year) return false;
  // The years beside it as well, for a photo from around New Year.
  for (var year = taken.year - 1; year <= taken.year + 1; year++) {
    if (year >= day.year) continue;
    final days = DateTime.utc(
      taken.year,
      taken.month,
      taken.day,
    ).difference(DateTime.utc(year, day.month, day.day)).inDays;
    if (days.abs() <= daysAround) return true;
  }
  return false;
}

DateTime _dayOf(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// At most [count] of [photos] to open, one from each year in turn, the latest
/// year first. Those of one year are spread over it, because photos taken one
/// after the other show the same.
List<CameraPhoto> photosToOpen(List<CameraPhoto> photos, int count) {
  final byYear = <int, List<CameraPhoto>>{};
  for (final photo in photos) {
    byYear.putIfAbsent(photo.item.addedAt.year, () => []).add(photo);
  }
  final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));
  final shares = <int, int>{for (final year in years) year: 0};
  var left = min(count, photos.length);
  while (left > 0) {
    for (final year in years) {
      if (left == 0) break;
      if (shares[year]! == byYear[year]!.length) continue;
      shares[year] = shares[year]! + 1;
      left--;
    }
  }
  final chosen = <List<CameraPhoto>>[
    for (final year in years) _spread(byYear[year]!, shares[year]!),
  ];
  return <CameraPhoto>[
    for (var turn = 0; turn < count; turn++)
      for (final ofYear in chosen)
        if (turn < ofYear.length) ofYear[turn],
  ];
}

List<CameraPhoto> _spread(List<CameraPhoto> photos, int count) {
  // The name says the time of day, also after a move.
  photos.sort((a, b) {
    final byDay = a.item.addedAt.compareTo(b.item.addedAt);
    return byDay != 0 ? byDay : a.name.compareTo(b.name);
  });
  return <CameraPhoto>[
    for (var i = 0; i < count; i++)
      photos[(2 * i + 1) * photos.length ~/ (2 * count)],
  ];
}
