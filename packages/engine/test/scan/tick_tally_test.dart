import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  test('the table counts what was seen and why it was not ticked', () async {
    final phone = phoneWith({
      1: FakeImage(words: 'Good Morning\nHave a nice day', bytes: 1),
      2: FakeImage(words: 'Good Morning zorp blick frund snarv', bytes: 2),
      3: FakeImage(words: 'Good Morning. Tax Invoice GSTIN', bytes: 3),
      4: FakeImage(words: 'Good Morning Jai Shri Ram', bytes: 4),
      5: FakeImage(words: 'Good Morning, see you at 5 pm', bytes: 5),
      6: FakeImage(words: 'Good Night', bytes: 6)
        ..closer = const CloserLook(showsPerson: true),
      7: FakeImage(words: '', bytes: 7),
      8: FakeImage(words: 'Good Night', bytes: 8, folder: 'DCIM/Camera/'),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final lines = (await engine.explainTicks()).split('\n');
    expect(
      lines,
      containsAll(<String>[
        '  Known so far: 7 of 8, equal files included',
        '  With a face or a person: 1',
        '  With words: 6, 1 of them papers',
        '  With a greeting: 6',
        '  With a word of faith: 1',
        'Greetings, festivals, birthdays and quotes: 6, 1 of them ticked',
        '  a paper: 1, for 0 the only reason',
        '  words of faith: 1, for 1 the only reason',
        '  a face or a person: 1, for 1 the only reason',
        '  goodMorning: 1 ticked, 0 not',
      ]),
    );
    // The words of papers are unfamiliar on a greeting too.
    expect(lines, contains('  unfamiliar words: 2, for 1 the only reason'));
    expect(lines, contains(startsWith('  a message: ')));
  });

  test('equal files of a paper count like it', () async {
    const words = 'Good Morning. Tax Invoice GSTIN';
    final phone = phoneWith({
      1: FakeImage(words: words, content: 'same', bytes: 3),
      2: FakeImage(words: words, content: 'same', bytes: 3),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    expect(
      await engine.explainTicks(),
      contains('  a paper: 2, for 0 the only reason'),
    );
  });

  test('after Stop it has the numbers so far', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 60; id++)
        id: FakeImage(words: 'Good Morning', bytes: id),
    });
    final engine = phone.engine();
    await for (final now in engine.scan()) {
      if (now.stage == ScanStage.reading && now.foundCount > 0) {
        await engine.cancelScan();
      }
    }
    final table = await engine.explainTicks();
    final seen = int.parse(
      RegExp(r'so far: (\d+) of 60').firstMatch(table)![1]!,
    );
    expect(seen, inInclusiveRange(1, 59));
    expect(table, contains('With a greeting: $seen'));
  });

  test('no word, name, folder or date of an image is in it', () async {
    final phone = phoneWith({
      1: FakeImage(
        words: 'Good Morning Zebulon Quixley 48213',
        name: 'IMG-20260610-WA0042.jpg',
        folder: 'Android/media/com.whatsapp/WhatsApp/Media/Zanzibar/',
        bytes: 987654,
      ),
      2: FakeImage(words: 'Tax Invoice Zebulon 48213', bytes: 2),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final table = (await engine.explainTicks()).toLowerCase();
    for (final secret in <String>[
      'zebulon', 'quixley', '48213', '2026', 'wa0042', 'zanzibar', //
      '987654', 'invoice', 'whatsapp',
    ]) {
      expect(table, isNot(contains(secret)));
    }
  });
}
