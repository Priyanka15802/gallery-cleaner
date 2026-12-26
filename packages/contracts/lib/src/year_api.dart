import 'models.dart';

/// What one year brought, in numbers only. No image, word or name is in it.
final class YearInForwards {
  const YearInForwards({
    required this.year,
    required this.counts,
    required this.byMonth,
    this.busiestDay,
    this.busiestDayCount = 0,
    this.topFestivalKey,
    this.topFestivalCount = 0,
  });

  final int year;

  /// How many of each kind: [Shelf.goodMorning], [Shelf.festivals],
  /// [Shelf.birthdays] and [Shelf.quotes]. Images of faith are never counted
  /// here. A kind without images is left out.
  final Map<Shelf, int> counts;

  /// Twelve numbers, January first.
  final List<int> byMonth;

  /// The day on which most of them came, without a time.
  final DateTime? busiestDay;
  final int busiestDayCount;

  /// For example `diwali-2026`.
  final String? topFestivalKey;
  final int topFestivalCount;

  int get total => counts.values.fold(0, (sum, n) => sum + n);
}

/// The same object is also the `EngineApi`. Track A implements it, Track B
/// calls it.
abstract interface class YearApi {
  /// Counts what the search has found, by the day on which each image came, and
  /// also what this app has moved to the bin since. Null until a search has
  /// finished, and for a [year] without any.
  Future<YearInForwards?> year(int year);
}
