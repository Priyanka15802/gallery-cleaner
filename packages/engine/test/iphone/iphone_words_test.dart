import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/iphone/iphone_words.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_iphone.dart';

FoundBox box(double left, double top, double right, double bottom) =>
    FoundBox(left: left, top: top, right: right, bottom: bottom);

ReadLine line(String text, double confidence, FoundBox box) =>
    ReadLine(text: text, confidence: confidence, box: box);

void main() {
  final top = box(0.1, 0.1, 0.9, 0.2);
  final bottom = box(0.1, 0.3, 0.9, 0.4);

  IphoneWords words({
    List<ReadLine> apple = const <ReadLine>[],
    List<ReadLine>? own = const <ReadLine>[],
    List<FoundBox> areas = const <FoundBox>[],
  }) => IphoneWords.from(
    reading('', lines: apple, hindiLines: own, textAreas: areas),
  );

  test("a Hindi line replaces Apple's guess at the same place", () {
    final found = words(
      apple: [
        line('YAIG', 1, box(0.12, 0.11, 0.88, 0.19)),
        line('Have a nice day', 1, bottom),
      ],
      own: [line('सुप्रभात', 0.97, top), line('Have a nioe day', 0.95, bottom)],
    );
    expect(found.text, 'सुप्रभात\nHave a nice day');
    expect(found.hasUnread, isFalse);
  });

  test('words of one line are put together from left to right', () {
    final found = words(
      own: [
        line('मुबारक', 0.98, box(0.5, 0.31, 0.9, 0.41)),
        line('शुभ रात्रि', 0.98, box(0.1, 0.5, 0.9, 0.6)),
        line('ईद', 0.98, box(0.1, 0.3, 0.4, 0.4)),
      ],
    );
    expect(found.text, 'ईद मुबारक\nशुभ रात्रि');
  });

  test('a line that nobody is sure of is not used, but known', () {
    final found = words(
      apple: [line('IH HA', 0.3, bottom)],
      own: [line('सुप्रभात', 0.97, top), line('तल काल क्', 0.54, bottom)],
    );
    expect(found.text, 'सुप्रभात');
    expect(found.hasUnread, isTrue);
  });

  // K0800 of the drawn cards, "Jai Mataji" in Gujarati. It was ticked.
  test('letters of another script that came out as Hindi are not trusted', () {
    final found = words(
      own: [line('४थ भाताछ', 0.81, top), line('सुप्रभात', 0.88, bottom)],
    );
    expect(found.text, '४थ भाताछ\nसुप्रभात');
    expect(found.seesUnread, isTrue);
    expect(found.hasUnread, isTrue);
  });

  test('one unsure line does not spoil a Hindi card', () {
    final found = words(
      own: [
        line('शुभ रात्रि', 0.82, top),
        line('आज का दिन खुशियाँ लाए', 0.97, bottom),
      ],
    );
    expect(found.hasUnread, isFalse);
  });

  test('flowers and dots are not writing', () {
    final found = words(
      own: [
        line('सुप्रभात', 0.97, top),
        line('x', 0.93, box(0.1, 0.7, 0.14, 0.73)),
        line('0000000', 0.8, box(0.1, 0.8, 0.9, 0.9)),
        line('', 0, box(0.5, 0.5, 0.6, 0.6)),
      ],
      areas: [top, box(0.5, 0.5, 0.6, 0.6)],
    );
    expect(found.text, 'सुप्रभात');
    expect(found.hasUnread, isFalse);
  });

  test('a line in a script without a single known letter is noticed', () {
    final found = words(own: [line('', 0, bottom)], areas: [bottom]);
    expect(found.hasUnread, isTrue);
  });

  test('Latin words that Apple overlooked are added when they are sure', () {
    final found = words(own: [line('Papa', 1, top), line('Jame', 0.6, bottom)]);
    expect(found.text, 'Papa');
    expect(found.hasUnread, isTrue);
  });

  test('without our models, writing that Apple could not read counts', () {
    expect(words(own: null, areas: [top]).hasUnread, isTrue);
    final read = words(
      own: null,
      apple: [line('Good morning', 1, top)],
      areas: [top],
    );
    expect(read.text, 'Good morning');
    expect(read.hasUnread, isFalse);
  });

  test('a guess of Apple counts as read only when our reader is sure too', () {
    final guess = [line('Good morning', 0.5, top)];
    expect(words(apple: guess).hasUnread, isTrue);
    expect(words(apple: guess, own: null).hasUnread, isTrue);
    expect(
      words(apple: guess, own: [line('Good morning', 0.95, top)]).hasUnread,
      isFalse,
    );
  });

  test('an image without a word may have been overlooked', () {
    expect(words().text, isEmpty);
    expect(words().hasUnread, isTrue);
  });
}
