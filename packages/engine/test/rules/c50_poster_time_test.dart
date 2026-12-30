// C50: when an image came, as a hint for posters with a person. The hint was
// tried and stays out of the engine (`docs/input/cards_result.md`, C50): on
// Android it showed 15 more of 82 photos of the person's own people on Take a
// look, and it would send far more than a tenth more images to be read. This
// test keeps the measurement: how often the hint would fire on the chat images
// of two years, spread as a real gallery might be.
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

void main() {
  final festivals = readRuleBook().festivals;

  test('the calendar knows Diwali 2026, with a day either side', () {
    expect(_nearFestival(DateTime(2026, 11, 7), festivals), isTrue);
    expect(_nearFestival(DateTime(2026, 11, 10), festivals), isTrue);
    // Bhai Dooj is near Diwali; 10 June 2026 is near no festival.
    expect(_nearFestival(DateTime(2026, 6, 10), festivals), isFalse);
  });

  // Every chat image of two years: as many each day, or three times as many
  // around a festival; at every hour alike, or between 7 am and 11 pm alike.
  // Which share of them would the hint send to be read?
  test('how often the hint fires over two years', () {
    final rows = <String>[];
    for (final festivalWeight in <int>[1, 3]) {
      for (final (fromHour, toHour) in <(int, int)>[(0, 24), (7, 23)]) {
        var all = 0, near = 0, onTheDay = 0, morning = 0, either = 0;
        for (
          var day = DateTime(2025);
          day.isBefore(DateTime(2027));
          day = DateTime(day.year, day.month, day.day + 1)
        ) {
          final isNear = _nearFestival(day, festivals);
          final isOn = _nearFestival(day, festivals, around: 0);
          final weight = isNear ? festivalWeight : 1;
          for (var hour = fromHour; hour < toHour; hour++) {
            final isMorning = hour >= _morningFrom && hour < _morningTo;
            all += weight;
            if (isNear) near += weight;
            if (isOn) onTheDay += weight;
            if (isMorning) morning += weight;
            if (isNear || isMorning) either += weight;
          }
        }
        String share(int n) => '${(100 * n / all).toStringAsFixed(1)}%';
        rows.add(
          '| ${festivalWeight}x around a festival, $fromHour to $toHour h '
          '| ${share(either)} | ${share(near)} | ${share(onTheDay)} '
          '| ${share(morning)} |',
        );
        // Even on the gentlest spread, each part of the hint alone reaches
        // more than the 19% that would make the search a tenth longer.
        expect(near / all, greaterThan(0.19));
        expect(morning / all, greaterThan(0.19));
      }
    }
    // ignore: avoid_print
    print(
      '| Gallery | both | festival days | the day itself | mornings |\n'
      '| --- | --- | --- | --- | --- |\n${rows.join('\n')}',
    );
  });
}

/// From 4 to before 11 in the morning.
const int _morningFrom = 4;
const int _morningTo = 11;

/// Within [around] days of a day of a festival that the calendar knows.
bool _nearFestival(
  DateTime day,
  List<Festival> festivals, {
  int around = 1,
}) {
  final at = DateTime.utc(day.year, day.month, day.day);
  for (final festival in festivals) {
    for (final (:start, :end) in festival.dates) {
      if (!at.isBefore(start.subtract(Duration(days: around))) &&
          !at.isAfter(end.add(Duration(days: around)))) {
        return true;
      }
    }
  }
  return false;
}
