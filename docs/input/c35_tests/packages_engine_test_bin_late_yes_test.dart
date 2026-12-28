// C35, finding 1 in docs/input/review_phone_code.md. Copy to
// packages/engine/test/bin/late_yes_test.dart and run with
// `flutter test test/bin/late_yes_test.dart` in packages/engine.
//
// The phone says yes to "Move to bin?" and moves the images a moment later,
// as Android already does after a no (see "a no that comes while the phone is
// already moving" in bin_test.dart). After a yes the engine looks only once,
// at once, and then forgets the images that are not there yet.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';

void main() {
  setUpAll(sqfliteFfiInit);

  test('a yes that the phone carries out a moment later', () async {
    final phone = FakePhone({
      for (var id = 1; id <= 4; id++)
        id: FakeImage(words: morning, bytes: 1000 + id),
    });
    addTearDown(phone.throwAway);
    final engine = phone.engine();
    await engine.scan().drain<void>();

    // Nothing moves at the moment of the answer, each image 300 ms later.
    phone.bin.stuck.addAll([1, 2, 3]);
    final moving = Completer<void>();
    phone.bin.whileAsking = () async {
      unawaited(() async {
        for (final id in [1, 2, 3]) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          phone.bin.inside.add(id);
        }
        moving.complete();
      }());
    };
    await engine.moveToBin(['1', '2', '3']);
    await moving.future;
    expect(phone.bin.inside, {1, 2, 3}, reason: 'the phone has moved them');

    // The app must still know them as its own: count them, and bring them back.
    expect((await engine.binState()).count, 3);
    phone.bin.stuck.clear();
    final back = await engine.restoreFromBin(['1', '2', '3']);
    expect(back.changedIds, unorderedEquals(['1', '2', '3']));
  });
}
