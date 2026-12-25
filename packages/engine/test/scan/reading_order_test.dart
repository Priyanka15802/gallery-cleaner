import 'package:contracts/contracts.dart';
import 'package:engine/src/scan/reading_order.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

void main() {
  final festivals = readRuleBook().festivals;

  /// The names of [images] in the order in which they are opened. A name that
  /// holds no date says nothing.
  List<String> order(
    Map<String, DateTime> images, {
    MediaSource Function(String name)? source,
    Set<DateTime> crowded = const {},
  }) =>
      ReadingOrder(
        festivals,
        crowdedMinutes: crowded.map(ReadingOrder.minuteOf).toSet(),
      ).sort([
        for (final MapEntry(key: name, value: at) in images.entries)
          (
            id: name,
            name: name,
            source: source?.call(name) ?? MediaSource.whatsapp,
            addedAt: at,
          ),
      ]);

  test('a morning is from 5 until 10 o\'clock', () {
    expect(
      order({
        'at 4:59': DateTime(2026, 6, 14, 4, 59),
        'at 5:00': DateTime(2026, 6, 11, 5),
        'at 9:59': DateTime(2026, 6, 10, 9, 59),
        'at 10:00': DateTime(2026, 6, 13, 10),
      }),
      ['at 5:00', 'at 9:59', 'at 4:59', 'at 10:00'],
    );
  });

  test('a festival counts all day, the days around it do not', () {
    expect(
      order({
        'republic day': DateTime(2027, 1, 26, 21),
        'the day after': DateTime(2027, 1, 27, 21),
        'a day in june': DateTime(2027, 6, 9, 21),
        'a morning': DateTime(2026, 6, 10, 7),
      }),
      ['republic day', 'a morning', 'a day in june', 'the day after'],
    );
  });

  test('chat apps are mixed, everything else comes last', () {
    expect(
      order({
        'whatsapp': DateTime(2026, 6, 10, 15),
        'whatsappBusiness': DateTime(2026, 6, 12, 15),
        'telegram': DateTime(2026, 6, 11, 15),
        'instagram': DateTime(2026, 6, 13, 7),
        'other': DateTime(2026, 6, 14, 15),
      }, source: MediaSource.values.byName),
      ['whatsappBusiness', 'telegram', 'whatsapp', 'other', 'instagram'],
    );
  });

  group('after a move to a new phone', () {
    final moved = DateTime(2026, 6, 20, 7, 30);

    test('the date in the name counts, for the festival and the order', () {
      expect(
        order({
          'IMG-20260610-WA0001.jpg': moved,
          'IMG-20260612-WA0001.jpg': moved,
          'IMG-20260126-WA0001.jpg': moved,
        }),
        [
          'IMG-20260126-WA0001.jpg',
          'IMG-20260612-WA0001.jpg',
          'IMG-20260610-WA0001.jpg',
        ],
      );
    });

    test('without a date in the name, neither hour nor day says anything', () {
      final onFestival = DateTime(2027, 1, 26, 7);
      final images = {
        'moved': onFestival,
        'received': DateTime(2026, 6, 10, 7),
      };
      expect(order(images), ['moved', 'received']);
      expect(order(images, crowded: {onFestival}), ['received', 'moved']);
    });

    test('a time that the name confirms is believed', () {
      expect(
        order(
          {
            'IMG-20260620-WA0001.jpg': moved,
            'later': DateTime(2026, 6, 24, 15),
          },
          crowded: {moved},
        ),
        ['IMG-20260620-WA0001.jpg', 'later'],
      );
    });
  });

  test('50,000 images are put in order quickly', () {
    final clock = Stopwatch()..start();
    order({
      for (var i = 0; i < 50000; i++)
        'image $i': DateTime(2023).add(Duration(minutes: 40 * i)),
    });
    expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
  });
}
