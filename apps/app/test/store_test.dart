import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/store_texts.dart';

void main() {
  test('the store texts match store/words and brand/brand.json', () {
    for (final MapEntry(key: path, value: text) in storeTexts().entries) {
      expect(
        File(path).existsSync() ? File(path).readAsStringSync() : null,
        text,
        reason: '$path is old. Run: bash store/make.sh',
      );
    }
  });

  test('every store text is short enough', () {
    expect(storeProblems(), isEmpty);
  });

  test('no store text belittles an image or promises too much', () {
    final words = RegExp(
      r'\b(junk|trash|spam|useless|best app|boost|speed up|fastest|pure|purify)\b|#1|कचरा|बेकार|कबाड़',
      caseSensitive: false,
    );
    for (final MapEntry(key: path, value: text) in storeTexts().entries) {
      expect(words.stringMatch(text), isNull, reason: path);
    }
  });
}
