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
    TextScript script,
  ) async => answer();
}

TextLine _line(String text) =>
    TextLine(text: text, left: 0, top: 0, right: 1, bottom: 0.1);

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
}
