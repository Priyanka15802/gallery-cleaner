import 'dart:convert';
import 'dart:io';

import 'package:app/l10n/app_text_en.dart';
import 'package:app/l10n/app_text_hi.dart';
import 'package:app/l10n/app_text_mr.dart';
import 'package:app/l10n/app_text_te.dart';
import 'package:app/src/screens/privacy_screen.dart';
import 'package:app/src/state/app_settings.dart';
import 'package:app/src/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../tool/brand.dart';

Set<String> _keys(String language) => (jsonDecode(
  File('lib/l10n/app_$language.arb').readAsStringSync(),
) as Map<String, dynamic>).keys.where((key) => !key.startsWith('@')).toSet();

void main() {
  test('the owner stands under the policy in the script of the language', () {
    expect(AppTextEn().ownerName, 'Nitin Vijay Pandit');
    expect(AppTextHi().ownerName, 'नितिन विजय पंडित');
    expect(AppTextMr().ownerName, 'नितिन विजय पंडित');
    expect(AppTextTe().ownerName, 'Nitin Vijay Pandit');
  });

  test('the copied brand files match brand/brand.json', () {
    for (final file in brandFiles().entries) {
      expect(
        File(file.key).readAsStringSync(),
        file.value,
        reason: 'Run: dart run tool/brand.dart',
      );
    }
    for (final icon in iconFiles.entries) {
      expect(
        File(icon.key).readAsBytesSync(),
        File(icon.value).readAsBytesSync(),
        reason: 'Run: dart run tool/brand.dart',
      );
    }
  });

  test('every text exists in every language', () {
    expect(_keys('hi'), _keys('en'));
    expect(_keys('mr'), _keys('en'));
    for (final language in waitingForReader.keys) {
      expect(_keys(language), _keys('en'), reason: language);
    }
  });

  for (final language in <String>['hi', 'mr', ...waitingForReader.keys]) {
    test('no English is left in $language', () {
      final texts = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      // WhatsApp, units, and names of buttons on a phone that is set to English.
      final allowed = RegExp(
        r'\bWhatsApp\b|\b(MB|KB|GB)\b|\([A-Z][A-Za-z -]+\)|'
        r'\{[a-z]+(, plural,|, select,)?|\b[a-z_]+\{',
      );
      for (final MapEntry(:key, :value) in texts.entries) {
        if (key.startsWith('@')) continue;
        final rest = (value as String).replaceAll(allowed, '');
        expect(RegExp('[A-Za-z]+').stringMatch(rest), isNull, reason: key);
      }
    });
  }

  test('the privacy policy says the same in every language', () {
    // The kind of each line: for which phone, heading, item or sentence.
    List<String?> kinds(String language) => <String?>[
      for (final line in File('assets/privacy/$language.txt').readAsLinesSync())
        RegExp('^(android: |iphone: |notice: |photo: |behind: )?(# |- )?')
            .stringMatch(line),
    ];
    expect(kinds('hi'), kinds('en'));
    expect(kinds('mr'), kinds('en'));
  });

  test('the privacy policy on one phone does not speak of the other', () {
    for (final language in <String>['en', 'hi', 'mr']) {
      final policy = File('assets/privacy/$language.txt').readAsStringSync();
      expect(
        privacyLines(policy, iPhone: true).join(),
        isNot(
          matches(RegExp('Google|Android|एंड्रॉइड|अँड्रॉइड|android:|iphone:')),
        ),
      );
      expect(
        privacyLines(policy, iPhone: false).join(),
        isNot(matches(RegExp('Apple|iPhone|आईफ़ोन|आयफोन|android:|iphone:'))),
      );
    }
  });

  test('the privacy policy names only what this build has', () {
    for (final (language, notice, photo, behind)
        in const <(String, String, String, String)>[
          ('en', 'Tell me when', 'own photos after', 'use other apps'),
          (
            'hi',
            'पूरी होने पर मुझे बताएँ',
            'सफ़ाई के बाद आपकी एक फ़ोटो',
            'दूसरे ऐप इस्तेमाल',
          ),
          (
            'mr',
            'पूर्ण झाल्यावर मला सांगा',
            'साफसफाईनंतर तुमचा एक फोटो',
            'दुसरी ॲप्स',
          ),
        ]) {
      final policy = File('assets/privacy/$language.txt').readAsStringSync();
      for (final has in const <bool>[true, false]) {
        final lines = privacyLines(
          policy,
          iPhone: false,
          notice: has,
          ownPhoto: !has,
          behind: has,
        ).join('\n');
        expect(lines.contains(notice), has, reason: language);
        expect(lines.contains(photo), !has, reason: language);
        expect(lines.contains(behind), has, reason: language);
        expect(lines, isNot(matches(RegExp('notice: |photo: |behind: '))));
      }
    }
  });

  test('no text belittles an image or promises speed', () {
    final words = RegExp(
      r'\b(junk|trash|spam|useless|best app|boost|speed up)\b|कचरा|बेकार|कबाड़|टाकाऊ|निरुपयोगी',
      caseSensitive: false,
    );
    for (final language in <String>['en', 'hi', 'mr']) {
      final file = File('lib/l10n/app_$language.arb').readAsStringSync();
      expect(words.stringMatch(file), isNull);
    }
  });

  test('the main sentences are the ones in PRODUCT.md', () {
    final en = AppTextEn();
    final hi = AppTextHi();
    expect(
      '${en.confirmTitle(214, '214')} ${en.confirmBody(214)}',
      'Move 214 images to the bin? You can bring them back for 30 days.',
    );
    expect(
      '${hi.confirmTitle(214, '214')} ${hi.confirmBody(214)}',
      '214 तस्वीरें बिन में डालें? 30 दिन तक आप इन्हें वापस ला सकते हैं।',
    );
    expect(
      en.binHolds(214, '214', '62 MB'),
      '214 images are in the bin. Empty it to free 62 MB.',
    );
    expect(
      hi.binHolds(214, '214', '62 MB'),
      '214 तस्वीरें बिन में हैं। बिन ख़ाली करने पर 62 MB जगह बनेगी।',
    );
  });

  test('dates use the same digits as the rest', () async {
    await initializeDateFormatting();
    final day = DateTime(2026, 12, 23);
    expect(AppTextEn().date(day), '23 December 2026');
    expect(AppTextHi().date(day), '23 दिसंबर 2026');
    expect(AppTextMr().date(day), '23 डिसेंबर 2026');
  });

  test('numbers and sizes', () {
    final en = AppTextEn();
    expect(en.number(123456), '1,23,456');
    expect(en.size(900), '1\u00A0KB');
    expect(en.size(61600000), '62\u00A0MB');
    expect(en.size(1540000000), '1.5\u00A0GB');
    expect(en.confirmTitle(1, '1'), 'Move 1 image to the bin?');
  });
}
