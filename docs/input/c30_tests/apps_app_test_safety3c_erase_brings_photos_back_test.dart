// Track C, task C30, third part, finding 1 in docs/input/safety3c.md. Fails on
// main of 27 December 2026 (1593760). Copy it to
// apps/app/test/safety3c_erase_brings_photos_back_test.dart and run
// `flutter test test/safety3c_erase_brings_photos_back_test.dart` in apps/app.
//
// "Not this one" promises that the app never shows that photo again, and
// "Don't show my photos here" turns the photos off. "Erase this app's data"
// forgets both (`KeptPhotoController.forget` and `PhoneNotes.forgetAll` in
// settings_screen.dart:112-121). After it, the photo that the person sent away
// can stand on Done again under "You kept this one", although its question
// names only "language, text size and reminders" (`eraseWhat`). These tests
// pass once the two choices outlive Erase, or once its question says that
// they go too.
import 'package:app/l10n/app_text.dart';
import 'package:app/src/state/kept_photo.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_phone.dart';

void main() {
  final day = DateTime(2026, 12, 28, 21);
  final nextDay = DateTime(2026, 12, 29, 21);

  Future<bool> eraseSaysSo() async {
    final text = await AppText.delegate.load(const Locale('en'));
    return RegExp(
      'photo[^.]*(after a clean|shown|not this one)|not this one',
      caseSensitive: false,
    ).hasMatch(text.eraseWhat);
  }

  /// As `_erase` in settings_screen.dart does it.
  Future<void> erase(KeptPhotoController kept, PhoneNotes notes) async {
    await kept.forget();
    await notes.forgetAll();
  }

  test('a photo sent away with "Not this one" stays away after Erase, '
      'or the question before Erase says that it may come back', () async {
    final phone = MemoryPhone();
    final notes = MemoryNotes();
    var now = day;
    final before = KeptPhotoController(phone, notes, () => now);
    await before.load();
    await before.prepare(const <String>[]);
    final first = before.take(moved: const <String>[]);
    expect(first, isNotNull);
    await before.shown(first!);
    await before.another(first);

    await erase(before, notes);
    now = nextDay;
    final after = KeptPhotoController(phone, notes, () => now);
    await after.load();
    await after.prepare(const <String>[]);
    final again = after.take(moved: const <String>[]);

    expect(
      again?.id != first.id || await eraseSaysSo(),
      isTrue,
      reason:
          'After Erase, Done shows ${first.id} again, which the person sent '
          'away with "Not this one", and the question before Erase names only '
          'language, text size and reminders.',
    );
  });

  test('"Don\'t show my photos here" holds after Erase, '
      'or the question before Erase says that it does not', () async {
    final phone = MemoryPhone();
    final notes = MemoryNotes();
    final before = KeptPhotoController(phone, notes, () => day);
    await before.load();
    await before.choose(on: false);

    await erase(before, notes);
    final after = KeptPhotoController(phone, notes, () => nextDay);
    await after.load();

    expect(
      !after.on || await eraseSaysSo(),
      isTrue,
      reason:
          'After Erase, the own photos are on again, and the question before '
          'Erase does not say so.',
    );
  });
}
