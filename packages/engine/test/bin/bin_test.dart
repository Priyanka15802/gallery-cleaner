import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:engine/src/bin/bin.dart';
import 'package:engine/src/bin/bin_messages.g.dart';
import 'package:engine/src/bin/phone_bin.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/scan/scan_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import '../scan/fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  /// Images 1 to [count], each 1000 bytes and its number.
  FakePhone greetings(int count) => phoneWith({
    for (var id = 1; id <= count; id++)
      id: FakeImage(words: morning, bytes: 1000 + id),
  });

  Future<Set<String>> shown(RealEngine engine) async => {
    for (final shelf in Shelf.values)
      for (final finding in await engine.findings(shelf, limit: 10000))
        finding.item.id,
  };

  test('moves, and brings back', () async {
    final phone = greetings(5);
    final engine = phone.engine();
    await engine.scan().drain<void>();

    final moved = await engine.moveToBin(['1', '2', '2']);
    expect(moved.changedIds, ['1', '2']);
    expect(moved.failedIds, isEmpty);
    expect(moved.bytes, 2003);
    expect(moved.cancelledByPerson, isFalse);
    expect(phone.bin.inside, {1, 2});
    expect(await shown(engine), {'3', '4', '5'});
    final shelf = (await engine.shelves()).single;
    expect(shelf.count, 3);
    expect(shelf.coverIds, isNot(contains('1')));
    final state = await engine.binState();
    expect((state.count, state.bytes), (2, 2003));
    expect(state.canRestoreInApp, isTrue);
    expect(state.canEmptyInApp, isTrue);

    final back = await engine.restoreFromBin(['1', '3']);
    expect(back.changedIds, ['1']);
    expect(back.failedIds, ['3'], reason: 'it is not in the bin');
    expect(await shown(engine), {'1', '3', '4', '5'});
    expect((await engine.binState()).count, 1);
  });

  test('empties only what we moved', () async {
    final phone = greetings(4);
    phone.bin.inside.add(4);
    final engine = phone.engine();
    await engine.moveToBin(['1', '2']);
    final result = await engine.emptyBin();
    expect(result.changedIds, unorderedEquals(['1', '2']));
    expect(result.bytes, 2003);
    expect(phone.images.keys, [3, 4]);
    expect(phone.bin.inside, {4});
    expect((await engine.binState()).count, 0);
  });

  test('a no changes nothing', () async {
    final phone = greetings(3);
    final engine = phone.engine();
    await engine.scan().drain<void>();
    phone.bin.answers.addAll([BinAnswer.no, BinAnswer.yes, BinAnswer.no]);
    final result = await engine.moveToBin(['1']);
    expect(result.cancelledByPerson, isTrue);
    expect(result.changedIds, isEmpty);
    expect(result.failedIds, isEmpty);
    expect(await shown(engine), {'1', '2', '3'});
    await engine.moveToBin(['1']);
    expect((await engine.emptyBin()).cancelledByPerson, isTrue);
    expect((await engine.binState()).count, 1);
  });

  group('5000 images', () {
    final ids = <String>[for (var id = 1; id <= 5000; id++) '$id'];

    test('are asked about in batches', () async {
      final phone = greetings(5000);
      final engine = phone.engine();
      expect((await engine.moveToBin(ids)).changedIds, ids);
      expect(phone.bin.questions, [2000, 2000, 1000]);
      expect((await engine.restoreFromBin(ids)).changedIds, hasLength(5000));
      expect(phone.bin.inside, isEmpty);
    });

    test('a no to the second batch keeps the first', () async {
      final phone = greetings(5000);
      phone.bin.answers.addAll([BinAnswer.yes, BinAnswer.no]);
      final result = await phone.engine().moveToBin(ids);
      expect(result.changedIds, hasLength(2000));
      expect(result.failedIds, isEmpty);
      expect(result.cancelledByPerson, isTrue);
      expect(phone.bin.questions, hasLength(2));
    });

    test('without a screen the rest has failed', () async {
      final phone = greetings(5000);
      phone.bin.answers.addAll([BinAnswer.yes, BinAnswer.noAnswer]);
      final result = await phone.engine().moveToBin(ids);
      expect(result.changedIds, hasLength(2000));
      expect(result.failedIds, hasLength(3000));
      expect(result.cancelledByPerson, isFalse);
    });
  });

  test('says which images the phone left as they were', () async {
    final phone = greetings(4);
    final engine = phone.engine();
    phone.bin.stuck.add(2);
    final moved = await engine.moveToBin(['1', '2', '3', '99', 'x']);
    expect(moved.changedIds, ['1', '3']);
    expect(moved.failedIds, unorderedEquals(['2', '99', 'x']));
    phone.bin.stuck
      ..clear()
      ..add(3);
    final emptied = await engine.emptyBin();
    expect(emptied.changedIds, ['1']);
    expect(emptied.failedIds, ['3']);
    expect((await engine.binState()).count, 1);
  });

  test('a question that the phone refuses is a failure, not a crash', () async {
    final phone = greetings(2);
    final reported = <FlutterErrorDetails>[];
    final before = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = before);
    phone.bin.whileAsking = () => throw StateError('refused');
    final result = await phone.engine().moveToBin(['1', '2']);
    FlutterError.onError = before;
    expect(result.failedIds, ['1', '2']);
    expect(result.cancelledByPerson, isFalse);
    expect(reported, hasLength(1));
  });

  test('never moves another image that got the same number', () async {
    final phone = greetings(2);
    final engine = phone.engine();
    await engine.scan().drain<void>();
    phone.images[1] = FakeImage(bytes: 777);
    final result = await engine.moveToBin(['1', '2']);
    expect(result.changedIds, ['2']);
    expect(result.failedIds, ['1']);
    expect(phone.bin.inside, {2});
  });

  test('never deletes another image that got the same number', () async {
    final phone = greetings(2);
    final engine = phone.engine();
    await engine.moveToBin(['1', '2']);
    phone.images[1] = FakeImage(bytes: 777);
    expect((await engine.emptyBin()).changedIds, ['2']);
    expect(phone.images.keys, [1]);
  });

  test('notices what happened in other apps', () async {
    final phone = greetings(3);
    final engine = phone.engine();
    await engine.scan().drain<void>();
    await engine.moveToBin(['1', '2', '3']);
    phone.bin.inside.remove(1);
    phone.images.remove(2);
    phone.bin.inside.remove(2);
    expect((await engine.binState()).count, 1);
    expect(await shown(engine), {'1'});
  });

  test('remembers after the app was closed, and through scans', () async {
    final phone = greetings(3);
    final before = phone.engine();
    await before.scan().drain<void>();
    await before.moveToBin(['1']);
    final after = phone.engine();
    await after.scan().drain<void>();
    expect(await shown(after), {'2', '3'});
    expect((await after.binState()).count, 1);
    await after.scan(fresh: true).drain<void>();
    expect((await after.binState()).count, 1);
    expect((await after.restoreFromBin(['1'])).changedIds, ['1']);
    await after.scan().drain<void>();
    expect(await shown(after), {'1', '2', '3'});
  });

  test('a scan ends without opening images in the bin', () async {
    final phone = greetings(3);
    final engine = phone.engine();
    await engine.moveToBin(['1']);
    final end = await engine.scan().last;
    expect((end.stage, end.done, end.total), (ScanStage.done, 2, 2));
    expect(phone.opened, unorderedEquals([2, 3]));
  });

  test('knows them if the app was closed while the phone asked', () async {
    final phone = greetings(3);
    phone.bin.whileAsking = () async {
      phone.bin.inside.addAll([1, 2]);
      phone.bin.whileAsking = null;
      final after = phone.engine();
      expect((await after.binState()).count, 2);
      expect(await shown(after), isNot(contains('1')));
    };
    await phone.engine().moveToBin(['1', '2']);
  });

  // Both found by blind taps (A49), on Android 16: 35 images were in the phone's
  // bin, and the app did not know them.
  test('a no that comes while the phone is already moving', () async {
    final phone = greetings(4);
    final engine = phone.engine();
    phone.bin.answers.add(BinAnswer.no);
    phone.bin.whileAsking = () async {
      unawaited(() async {
        for (final id in [1, 2, 3]) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          phone.bin.inside.add(id);
        }
      }());
    };
    final result = await engine.moveToBin(['1', '2', '3']);
    expect(result.changedIds, ['1', '2', '3']);
    expect((await engine.binState()).count, 3);
  });

  test('the person allows it after the app was closed and opened', () async {
    final phone = greetings(3);
    final counts = <int>[];
    phone.bin.whileAsking = () async {
      phone.bin.whileAsking = null;
      final after = phone.engine();
      counts.add((await after.binState()).count);
      phone.bin.inside.addAll([1, 2]);
      counts.add((await after.binState()).count);
    };
    await phone.engine().moveToBin(['1', '2']);
    expect(counts, [0, 2]);
  });

  test('later, what another app moves is not ours', () async {
    final phone = greetings(3);
    final store = await ScanStore.open(
      databaseFactoryFfiNoIsolate,
      '${phone.folder.path}/later.db',
      DecisionRules(readRuleBook()),
    );
    addTearDown(store.close);
    var time = DateTime(2026, 12, 28);
    final bin = Bin(
      phone: AndroidBin(phone.bin),
      store: () async => store,
      seesEverything: () async => true,
      now: () => time,
    );
    phone.bin.answers.add(BinAnswer.no);
    await bin.moveIn(['1']);
    time = time.add(Bin.mayStillMove * 2);
    expect((await bin.state()).count, 0);
    phone.bin.inside.add(1);
    expect((await bin.state()).count, 0);
  });

  test('the bin waits while the phone is still asking', () async {
    final phone = greetings(3);
    final engine = phone.engine();
    late Future<BinState> state;
    phone.bin.whileAsking = () async {
      state = engine.binState();
    };
    await engine.moveToBin(['1', '2']);
    expect((await state).count, 2);
  });

  test('without full access, what we cannot find still counts', () async {
    final phone = greetings(2);
    final engine = phone.engine();
    await engine.moveToBin(['1', '2']);
    final hidden = Map.of(phone.images);
    phone.images.clear();
    phone.granted = false;
    expect((await engine.binState()).count, 2);
    expect((await engine.emptyBin()).failedIds, unorderedEquals(['1', '2']));
    phone.images.addAll(hidden);
    phone.granted = true;
    expect((await engine.restoreFromBin(['1', '2'])).changedIds, hasLength(2));
  });

  test('no copy is suggested once the best one is in the bin', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 3; id++)
        id: FakeImage(content: 'same', bytes: 5000, words: 'Tea at four'),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final copies = await engine.findings(Shelf.copies);
    final best = copies.singleWhere((f) => f.isBestCopy).item.id;
    await engine.moveToBin([best]);
    expect(await engine.findings(Shelf.copies), isEmpty);
    await engine.scan().drain<void>();
    final left = await engine.findings(Shelf.copies);
    expect(left.where((f) => f.isBestCopy), hasLength(1));
    expect(left, hasLength(2));
  });

  test(
    'moving the copies leaves the best one alone on no copy shelf',
    () async {
      final phone = phoneWith({
        for (var id = 1; id <= 3; id++)
          id: FakeImage(content: 'same', bytes: 5000, words: 'Tea at four'),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      final ticked = <String>[
        for (final f in await engine.findings(Shelf.copies))
          if (f.tickedInAdvance) f.item.id,
      ];
      expect(ticked, hasLength(2));
      await engine.moveToBin(ticked);
      expect(await engine.findings(Shelf.copies), isEmpty);
      expect(await shown(engine), hasLength(1));
    },
  );

  test('erasing our data forgets the bin but touches no image', () async {
    final phone = greetings(2);
    final engine = phone.engine();
    await engine.moveToBin(['1']);
    await engine.wipeAppData();
    expect((await engine.binState()).count, 0);
    expect(phone.bin.inside, {1});
  });

  test('a bin that is closed to apps counts for 30 days', () async {
    final phone = greetings(2);
    final store = await ScanStore.open(
      databaseFactoryFfiNoIsolate,
      '${phone.folder.path}/closed.db',
      DecisionRules(readRuleBook()),
    );
    addTearDown(store.close);
    var today = DateTime(2026, 12, 1);
    final bin = Bin(
      phone: _ClosedBin(phone),
      store: () async => store,
      seesEverything: () async => true,
      now: () => today,
    );
    expect((await bin.moveIn(['1'])).changedIds, ['1']);
    expect((await bin.bringBack(['1'])).failedIds, ['1']);
    expect((await bin.empty()).failedIds, ['1']);
    final state = await bin.state();
    expect((state.count, state.canRestoreInApp), (1, false));
    today = DateTime(2027, 1, 2);
    expect((await bin.state()).count, 0);
  });
}

/// As on an iPhone: what goes in cannot be seen any more.
class _ClosedBin implements PhoneBin {
  _ClosedBin(FakePhone phone) : _open = AndroidBin(phone.bin);

  final AndroidBin _open;

  @override
  bool get isOpenToApps => false;

  @override
  int get batchSize => 100;

  @override
  Future<List<FileInBin>> look(List<String> ids) async => <FileInBin>[
    for (final file in await _open.look(ids))
      if (!file.inBin) file,
  ];

  @override
  Future<Map<String, bool>> stillThere(List<ListedFile> known) =>
      _open.stillThere(known);

  @override
  Future<List<PhotoInside>> cameraPhotosInside() async => const <PhotoInside>[];

  @override
  Future<BinAnswer> moveIn(List<String> ids) => _open.moveIn(ids);

  @override
  Future<BinAnswer> bringBack(List<String> ids) => throw UnsupportedError('');

  @override
  Future<BinAnswer> deleteForGood(List<String> ids) =>
      throw UnsupportedError('');
}
