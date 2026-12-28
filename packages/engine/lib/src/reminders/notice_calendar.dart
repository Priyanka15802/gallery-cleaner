import '../rules/rule_book.dart';

/// A notice that was shown, or on iPhone one that is planned.
typedef Notice = ({String festivalKey, DateTime at});

/// A festival that a notice may be about now, and the day on which it began.
typedef DueFestival = ({String key, DateTime start});

/// Decides on which days a notice may be shown.
final class NoticeCalendar {
  const NoticeCalendar(this.festivals);

  final List<Festival> festivals;

  /// A notice comes this many days after the festival at the latest.
  static const int _lastDay = 3;

  static const int mostInAMonth = 2;

  /// Festivals come close together. This keeps their notices apart.
  static const int _daysBetween = 7;

  /// The festival that a notice on [day] would be about, for example
  /// `diwali-2026`, or null when there should be none that day.
  ///
  /// While another festival is on or starts tomorrow, more cards are on their
  /// way, so it waits.
  String? festivalFor(DateTime day, Iterable<Notice> earlier) =>
      dueOn(day, earlier)?.key;

  /// As [festivalFor], with the first day of that festival.
  DueFestival? dueOn(DateTime day, Iterable<Notice> earlier) {
    final today = _dayOf(day);
    var inThisMonth = 0;
    for (final notice in earlier) {
      final at = _dayOf(notice.at);
      // Shown while the phone's clock was ahead. When it really was, nobody
      // knows, so it holds up no other festival.
      if (at.isAfter(today)) continue;
      if (today.difference(at).inDays < _daysBetween) return null;
      if (at.year == today.year && at.month == today.month) inThisMonth++;
    }
    if (inThisMonth >= mostInAMonth) return null;

    DueFestival? found;
    int? daysSince;
    for (final festival in festivals) {
      for (final (:start, :end) in festival.dates) {
        final since = today.difference(end).inDays;
        if (start.difference(today).inDays <= 1 && since <= 0) return null;
        if (since < 1 || since > _lastDay) continue;
        // The last one that ended.
        if (daysSince != null && since >= daysSince) continue;
        final key = '${festival.slug}-${start.year}';
        if (earlier.any((notice) => notice.festivalKey == key)) continue;
        daysSince = since;
        found = (key: key, start: DateTime(start.year, start.month, start.day));
      }
    }
    return found;
  }

  /// The notices of [days] days from [first] on, each at [hour] o'clock, for a
  /// phone that cannot check by itself.
  List<Notice> plan(
    DateTime first,
    Iterable<Notice> earlier, {
    required int days,
    required int hour,
  }) {
    final all = <Notice>[...earlier];
    final planned = <Notice>[];
    for (var i = 0; i < days; i++) {
      final at = DateTime(first.year, first.month, first.day + i, hour);
      final key = festivalFor(at, all);
      if (key == null) continue;
      final notice = (festivalKey: key, at: at);
      all.add(notice);
      planned.add(notice);
    }
    return planned;
  }

  /// In UTC, where every day has 24 hours.
  static DateTime _dayOf(DateTime time) =>
      DateTime.utc(time.year, time.month, time.day);
}
