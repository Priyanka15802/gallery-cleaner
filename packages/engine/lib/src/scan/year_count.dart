import 'package:contracts/contracts.dart';

import '../gallery/media_source.dart';
import '../rules/rule_book.dart';

/// The day on which an image came. Unless it [isSure], only its year is used.
typedef Arrival = ({DateTime day, bool isSure});

/// The shelves that a year counts. Never images of faith.
const Set<Shelf> yearKinds = <Shelf>{
  Shelf.goodMorning,
  Shelf.festivals,
  Shelf.birthdays,
  Shelf.quotes,
};

/// After a move to a new phone the time is that of the move, and the file name
/// still says the right day. Without one, a time that many images share
/// ([isCrowded]) says nothing about the day.
Arrival arrivalOf({
  required String name,
  required DateTime addedAt,
  required bool isCrowded,
}) {
  final added = addedAt.toLocal();
  final named = dayInName(name);
  // An image cannot come before the day it is named after. The one day is for
  // a phone that has crossed a time zone.
  if (named != null &&
      !named.isAfter(DateTime(added.year, added.month, added.day + 1))) {
    return (day: named, isSure: true);
  }
  return (
    day: DateTime(added.year, added.month, added.day),
    isSure: !isCrowded,
  );
}

/// When an image came, for the rules and for what the person reads about it. The
/// phone's own time, unless the file name says another day. Then it is noon of
/// that day, so that it stays the same day in a time zone nearby.
DateTime cameAt({required String name, required DateTime addedAt}) {
  final added = addedAt.toLocal();
  final day = arrivalOf(name: name, addedAt: addedAt, isCrowded: false).day;
  return day == DateTime(added.year, added.month, added.day)
      ? addedAt
      : DateTime(day.year, day.month, day.day, 12);
}

/// The festival of a card that came on [arrival]. [key] was chosen for
/// the same day, unless many images came at once. Null when no such festival was
/// near.
String? festivalOn(Arrival arrival, String? key, List<Festival> festivals) {
  if (key == null || !arrival.isSure) return null;
  final slug = key.substring(0, key.lastIndexOf('-'));
  for (final festival in festivals) {
    if (festival.slug != slug) continue;
    final near = festival.near(arrival.day);
    return near == null ? null : '$slug-${near.year}';
  }
  return null;
}

/// Adds up one [year].
final class YearCount {
  YearCount(this.year);

  final int year;
  final Map<Shelf, int> _counts = <Shelf, int>{};
  final List<int> _byMonth = List<int>.filled(12, 0);
  final Map<DateTime, int> _days = <DateTime, int>{};
  final Map<String, int> _festivals = <String, int>{};

  void add(Shelf shelf, Arrival arrival, String? festivalKey) {
    final (:day, :isSure) = arrival;
    if (day.year != year) return;
    _addOne(_counts, shelf);
    if (!isSure) return;
    _byMonth[day.month - 1]++;
    _addOne(_days, day);
    if (festivalKey != null) _addOne(_festivals, festivalKey);
  }

  /// Null when the year has none.
  YearInForwards? result() {
    if (_counts.isEmpty) return null;
    final day = _most(_days);
    final festival = _most(_festivals);
    return YearInForwards(
      year: year,
      counts: _counts,
      byMonth: _byMonth,
      busiestDay: day?.key,
      busiestDayCount: day?.value ?? 0,
      topFestivalKey: festival?.key,
      topFestivalCount: festival?.value ?? 0,
    );
  }

  static void _addOne<K>(Map<K, int> counts, K key) =>
      counts.update(key, (n) => n + 1, ifAbsent: () => 1);

  /// On equal terms the first, so that the answer is the same each time.
  static MapEntry<K, int>? _most<K extends Comparable<Object?>>(
    Map<K, int> counts,
  ) {
    MapEntry<K, int>? most;
    for (final entry in counts.entries) {
      if (most == null ||
          entry.value > most.value ||
          (entry.value == most.value && entry.key.compareTo(most.key) < 0)) {
        most = entry;
      }
    }
    return most;
  }
}
