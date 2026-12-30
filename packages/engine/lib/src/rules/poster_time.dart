import 'rule_book.dart';

/// C50: when an image came is a hint that costs nothing. Posters with a person
/// come around a festival, and good mornings come in the morning.
///
/// It decides nothing by itself. For an image from a chat with a face and no
/// camera details, it only says that its words are worth reading even when
/// nothing looks designed around the person (`DesignedAround`, C48). What the
/// words say decides, and such an image is never ticked.
final class PosterTime {
  const PosterTime({required this.festivalDays, required this.mornings});

  /// The hint as the engine uses it (`docs/input/cards_result.md`, C50).
  static const PosterTime used = PosterTime(festivalDays: true, mornings: false);

  /// Within [aroundFestival] days of a day of a festival that the calendar
  /// knows.
  final bool festivalDays;

  /// From [morningFrom] to before [morningTo] o'clock, when the time is known.
  final bool mornings;

  static const int aroundFestival = 1;
  static const int morningFrom = 4;
  static const int morningTo = 11;

  bool get isOff => !festivalDays && !mornings;

  /// [arrival] is when the image came, as the store keeps it: when only the
  /// day is known (from a file name, after a move to a new phone), it is noon,
  /// which is no morning.
  bool cameAt(DateTime arrival, List<Festival> festivals) =>
      (mornings && isMorning(arrival)) ||
      (festivalDays && isFestivalDay(arrival, festivals));

  static bool isMorning(DateTime arrival) {
    final hour = arrival.toLocal().hour;
    return hour >= morningFrom && hour < morningTo;
  }

  static bool isFestivalDay(DateTime arrival, List<Festival> festivals) {
    final local = arrival.toLocal();
    final day = DateTime.utc(local.year, local.month, local.day);
    for (final festival in festivals) {
      for (final (:start, :end) in festival.dates) {
        final from = start.subtract(const Duration(days: aroundFestival));
        final to = end.add(const Duration(days: aroundFestival));
        if (!day.isBefore(from) && !day.isAfter(to)) return true;
      }
    }
    return false;
  }
}
