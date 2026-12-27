import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/memories/own_photos.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

void main() {
  test('three days around the same date, in an earlier year', () {
    bool isNear(DateTime taken, DateTime day) =>
        isThisWeekInAnEarlierYear(taken, day);
    final day = DateTime(2026, 12, 27, 23, 30);
    expect(isNear(DateTime(2025, 12, 24, 1), day), isTrue);
    expect(isNear(DateTime(2025, 12, 23, 23), day), isFalse);
    expect(isNear(DateTime(2025, 12, 30, 23), day), isTrue);
    expect(isNear(DateTime(2025, 12, 31), day), isFalse);
    expect(isNear(DateTime(2014, 12, 27), day), isTrue);
    // This very week.
    expect(isNear(DateTime(2026, 12, 26), day), isFalse);
    expect(isNear(DateTime(2027, 12, 27), day), isFalse);
  });

  test('around New Year', () {
    final early = DateTime(2027, 1, 2);
    expect(isThisWeekInAnEarlierYear(DateTime(2025, 12, 30), early), isTrue);
    expect(isThisWeekInAnEarlierYear(DateTime(2026, 1, 5), early), isTrue);
    // Three days ago is no memory.
    expect(isThisWeekInAnEarlierYear(DateTime(2026, 12, 30), early), isFalse);
    final late = DateTime(2026, 12, 30);
    expect(isThisWeekInAnEarlierYear(DateTime(2025, 1, 2), late), isTrue);
    // The app says "This week in 2026", and that is now.
    expect(isThisWeekInAnEarlierYear(DateTime(2026, 1, 1), late), isFalse);
  });

  test('the 29th of February', () {
    final leap = DateTime(2028, 2, 29);
    expect(isThisWeekInAnEarlierYear(DateTime(2027, 2, 28), leap), isTrue);
    expect(isThisWeekInAnEarlierYear(DateTime(2024, 2, 29), leap), isTrue);
    final march = DateTime(2027, 3, 1);
    expect(isThisWeekInAnEarlierYear(DateTime(2024, 2, 27), march), isTrue);
    expect(isThisWeekInAnEarlierYear(DateTime(2024, 2, 26), march), isFalse);
  });

  test('the day a photo was taken', () {
    final moved = DateTime(2026, 6, 10, 8);
    DateTime? day(String name, {DateTime? changed, bool isCrowded = false}) =>
        dayTaken(
          name: name,
          addedAt: moved,
          changedAt: changed ?? moved,
          isCrowded: isCrowded,
        );
    final taken = DateTime(2024, 12, 25);
    expect(day('IMG_20241225_101112.jpg', isCrowded: true), taken);
    expect(day('PXL_20241225_101112123.jpg'), taken);
    expect(day('20241225_101112.jpg'), taken);
    expect(day('2024-12-25 10.11.12.jpg'), taken);
    expect(day('DSC_0001.jpg'), DateTime(2026, 6, 10));
    // Copied to this phone, together with others or alone.
    expect(day('DSC_0001.jpg', isCrowded: true), isNull);
    expect(day('DSC_0001.jpg', changed: taken), isNull);
    // A clock that was wrong.
    expect(day('IMG_20301225_101112.jpg'), isNull);
  });

  test('the photos to open are spread over the years and the days', () {
    CameraPhoto photo(int year, int id) => (
      name: 'IMG_${1000 + id}.jpg',
      item: MediaItem(
        id: '$year $id',
        source: MediaSource.camera,
        bytes: 1,
        width: 1,
        height: 1,
        addedAt: DateTime(year, 12, 25),
      ),
    );
    List<String> open(List<CameraPhoto> photos, int count) => [
      for (final photo in photosToOpen(photos, count)) photo.item.id,
    ];
    expect(open([], 12), isEmpty);
    expect(open([photo(2024, 1)], 12), ['2024 1']);
    final many = [
      for (var i = 0; i < 100; i++) photo(2025, i),
      photo(2023, 1),
      photo(2023, 2),
    ];
    final chosen = open(many, 6);
    expect(chosen, [
      '2025 12',
      '2023 1',
      '2025 37',
      '2023 2',
      '2025 62',
      '2025 87',
    ]);
    expect(open(many, 12).toSet(), hasLength(12));
    expect(open(many.take(5).toList(), 12).toSet(), hasLength(5));
  });

  group('words on a photo', () {
    final rules = DecisionRules(readRuleBook());
    final item = MediaItem(
      id: '1',
      source: MediaSource.camera,
      bytes: 1,
      width: 1,
      height: 1,
      addedAt: DateTime(2025, 12, 25),
    );
    for (final text in [
      '',
      'Welcome',
      'NIKE',
      'Shot on OnePlus',
      'vivo Y20\n2025/12/24 18:30',
      '24-12-2025',
    ]) {
      test('may be shown: "$text"', () {
        expect(rules.saysNoPaper(item, text), isTrue);
      });
    }
    for (final text in [
      'Government of India\nPriya\nDOB 01/01/1990\n1234 5678 9012',
      '1234 5678 9012',
      'Income Tax Department',
      'Tax invoice',
      // A bill can be so short.
      'Sharma Sweets',
      'Paid Rs 450',
      'Dr. Rao\nTab Crocin 1-0-1',
      'In loving memory',
      'Boarding pass',
      'Call 98200 11223',
      'KA 01 AB 1234',
      'one two three four five six seven eight nine',
    ]) {
      test('is left out: "$text"', () {
        expect(rules.saysNoPaper(item, text), isFalse);
      });
    }
    test('a plain light page is left out without a word', () {
      expect(rules.looksLikeNoPaper(const ImageLook(flatShare: 0.2)), isTrue);
      expect(
        rules.looksLikeNoPaper(
          const ImageLook(flatShare: 0.8, isPlainAndLight: true),
        ),
        isFalse,
      );
    });
  });
}
