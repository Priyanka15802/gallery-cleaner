import 'package:contracts/contracts.dart';

/// A year to look back at, in numbers only.
final class YearBack {
  const YearBack(this.numbers, {this.soFar = false});

  /// With fewer there is not much to tell.
  static const int from = 50;

  /// A busiest day or a top festival with fewer says nothing.
  static const int namedFrom = 3;

  final YearInForwards numbers;

  /// The year still has a good part to go.
  final bool soFar;

  /// Whether most images have a day that can be trusted. After a move to a new
  /// phone many have none, and those that are left would name a wrong busiest
  /// day. The months hold only images with a day.
  bool get daysAreKnown =>
      numbers.byMonth.fold(0, (sum, n) => sum + n) * 4 >= numbers.total * 3;

  int get mornings => numbers.counts[Shelf.goodMorning] ?? 0;

  /// Good mornings are what the page begins with, unless another kind came
  /// more often. Then it begins with all of them together.
  bool get morningsFirst => numbers.counts.values.every((n) => n <= mornings);
}

/// The year that is worth a look on [now]. In January that is the last one,
/// and only from February to November it is a year "so far". Null when it has
/// too little to tell, before a search has finished, and with an engine that
/// cannot count years.
Future<YearBack?> readYearBack(EngineApi engine, DateTime now) async {
  if (engine is! YearApi) return null;
  final january = now.month == DateTime.january;
  final numbers = await (engine as YearApi).year(
    january ? now.year - 1 : now.year,
  );
  if (numbers == null || numbers.total < YearBack.from) return null;
  return YearBack(numbers, soFar: !january && now.month != DateTime.december);
}
