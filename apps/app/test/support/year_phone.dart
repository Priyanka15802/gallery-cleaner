import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';

/// A pretend phone that knows one year in numbers.
class YearPhone extends PretendGallery {
  YearPhone([YearInForwards? numbers, PhotoAccess access = PhotoAccess.full])
    : numbers = numbers ?? full,
      super(count: 300, startAccess: access, tick: Duration.zero);

  final YearInForwards numbers;

  /// Every year that was asked for.
  final List<int> asked = <int>[];

  static final YearInForwards full = YearInForwards(
    year: 2026,
    counts: const <Shelf, int>{
      Shelf.goodMorning: 1240,
      Shelf.festivals: 486,
      Shelf.birthdays: 73,
      Shelf.quotes: 318,
    },
    byMonth: const <int>[
      210,
      160,
      190,
      150,
      140,
      120,
      130,
      190,
      170,
      240,
      317,
      100,
    ],
    busiestDay: DateTime(2026, 11, 8),
    busiestDayCount: 86,
    topFestivalKey: 'diwali-2026',
    topFestivalCount: 142,
  );

  /// The longest festival name, all four kinds and more festivals than good
  /// mornings.
  static final YearInForwards festive = YearInForwards(
    year: 2027,
    counts: const <Shelf, int>{
      Shelf.goodMorning: 1,
      Shelf.festivals: 12486,
      Shelf.birthdays: 1,
      Shelf.quotes: 1,
    },
    byMonth: const <int>[12489, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    busiestDay: DateTime(2027, 9, 28),
    busiestDayCount: 1086,
    topFestivalKey: 'guru-nanak-jayanti-2027',
    topFestivalCount: 1142,
  );

  @override
  Future<YearInForwards?> year(int year) async {
    asked.add(year);
    return year == numbers.year ? numbers : null;
  }
}
