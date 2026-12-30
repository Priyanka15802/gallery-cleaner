// C50: when an image came, as a hint for posters with a person. The test checks
// the hint, and prints how often it would fire on chat images that came over
// two years, spread as a real gallery might be (`docs/input/cards_result.md`).
import 'package:engine/src/rules/poster_time.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

void main() {
  final festivals = readRuleBook().festivals;

  group('the hint', () {
    const both = PosterTime(festivalDays: true, mornings: true);
    test('Diwali 2026 and a day either side', () {
      expect(both.cameAt(DateTime(2026, 11, 7, 20), festivals), isTrue);
      expect(both.cameAt(DateTime(2026, 11, 10, 20), festivals), isTrue);
      // Bhai Dooj is near Diwali; 10 June 2026 is near no festival.
      expect(both.cameAt(DateTime(2026, 6, 10, 20), festivals), isFalse);
    });
    test('the morning, from 4 to 11', () {
      expect(both.cameAt(DateTime(2026, 6, 10, 4), festivals), isTrue);
      expect(both.cameAt(DateTime(2026, 6, 10, 10, 59), festivals), isTrue);
      expect(both.cameAt(DateTime(2026, 6, 10, 11), festivals), isFalse);
      expect(both.cameAt(DateTime(2026, 6, 10, 3, 59), festivals), isFalse);
    });
    test('a day known only from a file name is noon, which is no morning', () {
      expect(PosterTime.isMorning(DateTime(2026, 6, 3, 12)), isFalse);
    });
  });

  // Every chat image of two years: as many each day, or three times as many
  // around a festival; at every hour alike, or between 7 am and 11 pm alike.
  // How many of them would the hint send to be read?
  test('how often the hint fires over two years', () {
    final rows = <String>[];
    for (final festivalWeight in <int>[1, 3]) {
      for (final (fromHour, toHour) in <(int, int)>[(0, 24), (7, 23)]) {
        var all = 0, festive = 0, morning = 0, either = 0, onTheDay = 0;
        for (
          var day = DateTime(2025);
          day.isBefore(DateTime(2027));
          day = DateTime(day.year, day.month, day.day + 1)
        ) {
          final nearFestival = PosterTime.isFestivalDay(day, festivals);
          final weight = nearFestival ? festivalWeight : 1;
          for (var hour = fromHour; hour < toHour; hour++) {
            final at = DateTime(day.year, day.month, day.day, hour, 30);
            final isMorning = PosterTime.isMorning(at);
            all += weight;
            if (nearFestival) festive += weight;
            if (isMorning) morning += weight;
            if (nearFestival || isMorning) either += weight;
          }
          if (_onFestivalDay(day, festivals)) onTheDay += weight * (toHour - fromHour);
        }
        String share(int n) => '${(100 * n / all).toStringAsFixed(1)}%';
        rows.add(
          '| ${festivalWeight}x around a festival, $fromHour to $toHour h '
          '| ${share(either)} | ${share(festive)} | ${share(onTheDay)} '
          '| ${share(morning)} |',
        );
      }
    }
    // ignore: avoid_print
    print(
      '| Gallery | both | festival days | the day itself | mornings |\n'
      '| --- | --- | --- | --- | --- |\n${rows.join('\n')}',
    );
  });
}

bool _onFestivalDay(DateTime day, List<dynamic> festivals) {
  final at = DateTime.utc(day.year, day.month, day.day);
  for (final festival in festivals) {
    for (final (:DateTime start, :DateTime end) in festival.dates) {
      if (!at.isBefore(start) && !at.isAfter(end)) return true;
    }
  }
  return false;
}
