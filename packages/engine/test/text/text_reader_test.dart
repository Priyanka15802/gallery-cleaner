import 'package:engine/src/text/text_messages.g.dart';
import 'package:engine/src/text/text_reader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Phone extends TextApi {
  _Phone(this.answer);

  final List<TextLine>? Function() answer;

  @override
  Future<List<TextLine>?> readText(
    String uri,
    int maxPixels,
    int reader,
    double top,
    double bottom,
  ) async => answer();
}

TextLine _line(String text, [double confidence = 0.9]) => TextLine(
  text: text,
  left: 0,
  top: 0,
  right: 1,
  bottom: 0.1,
  confidence: confidence,
);

void main() {
  Future<ImageText?> read(List<TextLine>? Function() answer) =>
      TextReader(_Phone(answer)).read('content://media/1');

  test('joins the lines', () async {
    final found = await read(() => [_line('सुप्रभात'), _line('Good Morning')]);
    expect(found!.text, 'सुप्रभात\nGood Morning');
    expect(found.lines, hasLength(2));
  });

  test('an image without words is not a missing image', () async {
    expect((await read(() => []))!.text, isEmpty);
    expect(await read(() => null), isNull);
  });

  test('a failure is not taken for an image without words', () async {
    await expectLater(
      read(() => throw PlatformException(code: 'error')),
      throwsA(isA<PlatformException>()),
    );
  });

  test('it says when there is writing that the model does not know', () async {
    // Each line as Android 15 read it on an emulator.
    Future<bool> sees(String text, double confidence) async =>
        (await read(() => [_line('11:36'), _line(text, confidence)]))!
            .seesUnread;
    for (final (script, text, confidence) in const [
      ('Tamil', 'চT6o6া LDT66', 0.47),
      ('Telugu', '৯১0d১১ ১0%\$৫&0 508y', 0.29),
      ('Kannada', 'টळ उde) Sdo23९८', 0.29),
      ('Malayalam', 'mo6g 60l@5 olslodে og', 0.25),
      ('Gujarati', 'stवे साे घरे आे', 0.38),
      ('Punjabi', 'रह्टी लिभडुह ठा बुसीं', 0.45),
      // Read well, but no rule knows Bengali.
      ('Bengali', 'ওষুধ আনতে ভুলো না', 0.85),
    ]) {
      expect(await sees(text, confidence), isTrue, reason: script);
    }
    for (final (what, text, confidence) in const [
      ('English', 'Display and brightness', 0.88),
      ('Hindi', 'आपकी बुकिंग हो गई है', 0.71),
      ('a tree', '॥ ।', 0.22),
      ('windows', 'EEEEEEEEEEEE', 0.33),
      ('a dark clock', '৮:8', 0.43),
    ]) {
      expect(await sees(text, confidence), isFalse, reason: what);
    }
  });

  test('Bengali digits in other lines become what was drawn', () async {
    expect(withoutBengaliDigits('Bill No: 0০০85733'), 'Bill No: 00085733');
    expect(withoutBengaliDigits('১hubh Prabhat'), 'Shubh Prabhat');
    expect(withoutBengaliDigits('दिनांक: 11/0৪/2025'), 'दिनांक: 11/08/2025');
    expect(withoutBengaliDigits('শুভ সকাল ২০২৬'), 'শুভ সকাল ২০২৬');
    final found = await read(() => [_line('A/C No: 00০0')]);
    expect(found!.text, 'A/C No: 0000');
  });
}
