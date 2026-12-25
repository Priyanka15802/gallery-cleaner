import 'dart:io';

import 'package:app/src/state/app_settings.dart';
import 'package:app/src/state/phone_language.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Android 13 and later, which keeps a language for each app.
class _Phone implements PhoneLanguage {
  _Phone(this.chosen);

  String? chosen;

  @override
  Future<String?> read() async => chosen;

  @override
  Future<void> write(String? language) async => chosen = language ?? '';
}

void main() {
  test('the phone offers the same languages as the app', () {
    final offered = RegExp('<locale android:name="(.*?)"').allMatches(
      File('android/app/src/main/res/xml/locale_config.xml').readAsStringSync(),
    );
    expect(<String?>[for (final m in offered) m[1]], languages.keys);
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:localeConfig="@xml/locale_config"'),
    );
  });

  test('a choice in the app reaches the phone, and the other way', () async {
    final phone = _Phone('');
    final notes = MemoryNotes();
    final settings = AppSettings(notes, phone: phone);
    await settings.load();
    expect(settings.locale, isNull);

    settings.locale = const Locale('hi');
    await pumpEventQueue();
    expect(phone.chosen, 'hi');

    phone.chosen = 'mr';
    await settings.followPhone();
    expect(settings.locale, const Locale('mr'));

    // "System default" in the phone's settings.
    phone.chosen = '';
    final again = AppSettings(notes, phone: phone);
    await again.load();
    expect(again.locale, isNull);
  });

  test('a choice from before the phone kept one is not lost', () async {
    final notes = MemoryNotes();
    final old = AppSettings(notes, phone: _Phone(null));
    await old.load();
    old.locale = const Locale('hi');
    await pumpEventQueue();

    final updated = _Phone('');
    final settings = AppSettings(notes, phone: updated);
    await settings.load();
    expect(settings.locale, const Locale('hi'));
    expect(updated.chosen, 'hi');
  });

  test('erasing also clears the choice in the phone', () async {
    final phone = _Phone('hi');
    final settings = AppSettings(MemoryNotes(), phone: phone);
    await settings.load();
    expect(settings.locale, const Locale('hi'));
    settings.reset();
    await pumpEventQueue();
    expect(phone.chosen, '');
  });
}
