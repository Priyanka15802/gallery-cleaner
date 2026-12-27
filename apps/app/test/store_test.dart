import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/store_texts.dart';

/// Whether every [T] is also an [Api].
bool _isA<T, Api>() => <T>[] is List<Api>;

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

  // Only this way round. The day the engine learns it, nothing breaks, and the
  // sentences come from store/words/waiting.
  test('the notes for reviewers name only what the real engine has', () {
    for (final store in const <String>['google', 'apple']) {
      final notes = File('$storeFolder/ready/forms/notes_for_$store.txt')
          .readAsStringSync();
      if (!_isA<RealEngine, MemoryApi>()) {
        expect(notes, isNot(contains('own camera photos')), reason: store);
      }
      if (!_isA<RealReminders, SearchNoticeApi>()) {
        expect(notes, isNot(contains('Tell me when')), reason: store);
      }
    }
  });

  test('every store text is short enough', () {
    expect(storeProblems(), isEmpty);
  });

  test('every picture is there and has the size its store asks for', () {
    final expected = <String, (int, int)>{
      for (final folder in storeLanguages.values) ...<String, (int, int)>{
        'google_play/$folder/feature_graphic.png': (1024, 500),
        for (final screen in storeScreens) ...<String, (int, int)>{
          'google_play/$folder/${screenshotName(screen)}': (1080, 1920),
          'app_store/$folder/iphone_large/${screenshotName(screen)}': (
            1320,
            2868,
          ),
          'app_store/$folder/iphone_medium/${screenshotName(screen)}': (
            1206,
            2622,
          ),
        },
      },
      'google_play/icon_512.png': (512, 512),
    };
    const ready = '$storeFolder/ready';
    final there = <String>{
      for (final file in Directory(ready).listSync(recursive: true))
        if (file.path.endsWith('.png')) file.path.substring(ready.length + 1),
    };
    // An old name left behind would be uploaded with the others.
    expect(there, expected.keys.toSet());

    for (final MapEntry(key: path, value: size) in expected.entries) {
      final bytes = File('$ready/$path').readAsBytesSync();
      // A PNG names its width, height and colours at the start.
      final header = ByteData.sublistView(bytes, 16, 26);
      expect((header.getUint32(0), header.getUint32(4)), size, reason: path);
      // 2 is colour without an alpha channel. Only Google's icon has one.
      final colours = path.endsWith('icon_512.png') ? 6 : 2;
      expect(header.getUint8(9), colours, reason: path);
      expect(bytes.length, lessThan(8 * 1024 * 1024), reason: path);
    }
    expect(
      File('$ready/google_play/icon_512.png').lengthSync(),
      lessThanOrEqualTo(1024 * 1024),
    );
  });

  test('no store text belittles an image or promises too much', () {
    final words = RegExp(
      r'\b(junk|trash|spam|useless|best app|boost|speed up|fastest|pure|purify)\b|#1|कचरा|बेकार|कबाड़',
      caseSensitive: false,
    );
    for (final MapEntry(key: path, value: text) in storeTexts().entries) {
      expect(words.stringMatch(text), isNull, reason: path);
    }
    for (final code in storeLanguages.keys) {
      for (final line in filmWords(code).values) {
        expect(words.stringMatch(line), isNull, reason: 'the film in $code');
      }
    }
  });

  test('the film has the same lines in every language', () {
    for (final code in storeLanguages.keys) {
      expect(filmWords(code).keys, filmWords('en').keys, reason: code);
    }
  });
}
