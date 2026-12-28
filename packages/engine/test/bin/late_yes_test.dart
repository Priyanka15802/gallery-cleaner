// Android may say yes to "Move to bin?" and carry it out a moment later, as it
// does after a no (see "a no that comes while the phone is already moving" in
// bin_test.dart).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone greetings() {
    final phone = FakePhone({
      for (var id = 1; id <= 4; id++)
        id: FakeImage(words: morning, bytes: 1000 + id),
    });
    addTearDown(phone.throwAway);
    return phone;
  }

  test('a yes that the phone carries out a moment later', () async {
    final phone = greetings();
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
    final moved = await engine.moveToBin(['1', '2', '3']);
    expect(moved.changedIds, ['1', '2', '3']);
    expect(moved.failedIds, isEmpty);
    await moving.future;
    expect(phone.bin.inside, {1, 2, 3}, reason: 'the phone has moved them');

    // The app must still know them as its own: count them, and bring them back.
    expect((await engine.binState()).count, 3);
    phone.bin.stuck.clear();
    phone.bin.whileAsking = null;
    final back = await engine.restoreFromBin(['1', '2', '3']);
    expect(back.changedIds, unorderedEquals(['1', '2', '3']));
  });

  test('one that comes after we have stopped looking is still ours', () async {
    final phone = greetings();
    final engine = phone.engine();
    phone.bin.stuck.addAll([1, 2]);
    expect((await engine.moveToBin(['1', '2'])).failedIds, ['1', '2']);
    expect((await engine.binState()).count, 0);
    phone.bin.inside.addAll([1, 2]);
    expect((await engine.binState()).count, 2);
  });

  test('bringing back and emptying may take a moment too', () async {
    final phone = greetings();
    final engine = phone.engine();
    await engine.moveToBin(['1', '2', '3']);
    phone.bin.stuck.addAll([1, 2, 3]);
    void later(void Function() change) => phone.bin.whileAsking = () async {
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 300), change),
      );
    };
    later(() => phone.bin.inside.remove(1));
    final back = await engine.restoreFromBin(['1']);
    expect(back.changedIds, ['1']);
    expect(back.failedIds, isEmpty);

    later(() {
      phone.bin.inside.clear();
      phone.images
        ..remove(2)
        ..remove(3);
    });
    final emptied = await engine.emptyBin();
    expect(emptied.changedIds, unorderedEquals(['2', '3']));
    expect(emptied.failedIds, isEmpty);
  });
}
