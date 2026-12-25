import 'package:engine/src/reminders/notice_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

void main() {
  final calendar = NoticeCalendar(readRuleBook().festivals);
  List<Notice> plan(DateTime from, int days) =>
      calendar.plan(from, const <Notice>[], days: days, hour: 10);
  String? on(int year, int month, int day, [List<Notice> earlier = const []]) =>
      calendar.festivalFor(DateTime(year, month, day, 2), earlier);

  test('from the day after a festival until the third day', () {
    expect(on(2026, 12, 24), isNull);
    expect(on(2026, 12, 25), isNull);
    expect(on(2026, 12, 26), 'christmas-2026');
    expect(on(2026, 12, 28), 'christmas-2026');
    expect(on(2026, 12, 29), isNull);
  });

  test('waits while the next festival is on or starts tomorrow', () {
    // Dhanteras is on 6 November, Diwali on the 8th and 9th.
    expect(on(2026, 11, 7), isNull);
    expect(on(2026, 11, 9), isNull);
  });

  test('once for each festival', () {
    final told = [
      (festivalKey: 'christmas-2026', at: DateTime(2026, 12, 26, 2)),
    ];
    expect(on(2026, 12, 27, told), isNull);
  });

  test('in five years never more than two in a month, always apart', () {
    final all = plan(DateTime(2024), 5 * 366);
    expect(all, hasLength(greaterThan(50)));
    final months = <String, int>{};
    for (final (i, notice) in all.indexed) {
      final month = '${notice.at.year}-${notice.at.month}';
      months[month] = (months[month] ?? 0) + 1;
      if (i > 0) {
        final gap = notice.at.difference(all[i - 1].at);
        expect(gap.inHours, greaterThanOrEqualTo(7 * 24));
      }
    }
    expect(
      months.values.every((n) => n <= NoticeCalendar.mostInAMonth),
      isTrue,
    );
    expect(all.map((n) => n.festivalKey).toSet(), hasLength(all.length));
  });

  test('the busy season from Durga Puja to Chhath gets four notices', () {
    final keys = plan(
      DateTime(2026, 10),
      75,
    ).map((n) => '${n.at.month}/${n.at.day} ${n.festivalKey}');
    expect(keys, <String>[
      '10/22 durga-puja-2026',
      '10/30 karwa-chauth-2026',
      '11/12 bhai-dooj-2026',
      '11/19 chhath-2026',
    ]);
  });
}
