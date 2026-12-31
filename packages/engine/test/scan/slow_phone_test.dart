import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/src/iphone/iphone_bin.dart';
import 'package:engine/src/iphone/iphone_gallery.dart';
import 'package:engine/src/iphone/iphone_images.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../iphone/fake_iphone.dart';
import '../rules/read_rule_book.dart';
import 'fake_phone.dart';

/// B72: a phone as slow as the owner's Galaxy M31 seemed to be. Within the first
/// seconds a number grows and pictures pass by, whatever the phone still waits
/// for.
void main() {
  const morning = 'Good morning, have a lovely day';

  /// The clock below is the real one. A machine that is busy with other work
  /// needed 1.14 seconds once instead of less than one, so it gets two more
  /// goes. An engine that waits for the phone fails all three.
  const busy = 2;

  /// What is slow on each of these phones.
  const phones = {
    'its notes take 20 seconds to open': (20, 0, 0, 0),
    'the list takes 30 seconds': (0, 30, 0, 0),
    'the readers need 15 seconds to load': (0, 0, 15, 0),
    'the first image needs 10 seconds to open': (0, 0, 0, 10),
    'all of them together': (20, 30, 15, 10),
  };

  /// What the person can see in the first two seconds.
  Future<void> expectSomething(
    RealEngine engine, {
    required bool grows,
    required Set<String> camera,
  }) async {
    final clock = Stopwatch()..start();
    Duration? firstWord;
    Duration? firstNumber;
    final numbers = <int>{};
    final pictures = <String, Duration>{};
    final looking = engine.lookingAt.listen(
      (id) => pictures.putIfAbsent(id, () => clock.elapsed),
    );
    final scan = engine.scan().listen((now) {
      firstWord ??= clock.elapsed;
      if (now.total == 0) return;
      firstNumber ??= clock.elapsed;
      numbers.add(now.total);
    });
    await Future<void>.delayed(const Duration(seconds: 2));
    unawaited(engine.cancelScan());
    unawaited(scan.cancel());
    await looking.cancel();

    expect(firstWord, lessThan(const Duration(milliseconds: 500)));
    expect(firstNumber, lessThan(const Duration(seconds: 1)));
    if (grows) expect(numbers.length, greaterThan(1));
    // The app shows three at a time.
    final times = pictures.values.toList()..sort();
    expect(times.length, greaterThanOrEqualTo(3));
    expect(times[2], lessThan(const Duration(milliseconds: 1500)));
    expect(pictures.keys.toSet().intersection(camera), isEmpty);
  }

  for (final MapEntry(key: what, value: (notes, list, readers, image))
      in phones.entries) {
    Duration seconds(num n) => Duration(milliseconds: (n * 1000).round());

    test('Android: $what', () async {
      final phone = FakePhone({
        for (var id = 1; id <= 3000; id++)
          id: FakeImage(
            words: morning,
            folder: id.isEven ? whatsapp : 'DCIM/Camera/',
            bytes: 1000 + id,
            pattern: id,
          ),
      });
      addTearDown(phone.throwAway);
      phone.later.beforeTurn = () => Future<void>.delayed(seconds(notes));
      phone.listingOne = seconds(list / 3000);
      phone.beforeOpening = (_) => Future<void>.delayed(seconds(image));
      phone.beforeReading = (_) => Future<void>.delayed(seconds(readers));
      await expectSomething(
        phone.engine(),
        grows: true,
        camera: {for (var id = 1; id <= 3000; id += 2) '$id'},
      );
    }, retry: busy);

    test('iPhone: $what', () async {
      final folder = Directory.systemTemp.createTempSync('slow');
      addTearDown(() => folder.deleteSync(recursive: true));
      final photos = _SlowPhotos(
        [
          for (var n = 0; n < 3000; n++)
            photo('p$n', bytes: 1000 + n, hasCameraExtras: n.isOdd),
        ],
        listingOne: seconds(list / 3000),
        image: seconds(image + readers),
        chats: [for (var n = 0; n < 3000; n += 2) 'p$n'],
      );
      final phone = FakeIphone(folder: folder.path);
      final later = FakeLater()
        ..beforeTurn = () => Future<void>.delayed(seconds(notes));
      await expectSomething(
        RealEngine(
          later: later,
          condition: FakeCondition(),
          phone: phone,
          gallery: IphoneGallery(phone, photos),
          images: IphoneImages(photos),
          bin: IphoneBin(photos),
          databases: databaseFactoryFfiNoIsolate,
          loadRules: () async => readRuleBook(),
        ),
        // An iPhone says no more names before we know which ones are missing.
        grows: notes == 0,
        camera: {for (var n = 1; n < 3000; n += 2) 'p$n'},
      );
    }, retry: busy);
  }

  test('after an update the old finds come back step by step, without a tick '
      'before they are judged', () async {
    final phone = FakePhone({
      for (var id = 1; id <= 400; id++)
        id: FakeImage(words: morning, bytes: 1000 + id, pattern: id),
    });
    addTearDown(phone.throwAway);
    await phone.engine().scan().drain<void>();
    final path = '${phone.folder.path}/scan.db';
    final notes = await databaseFactoryFfiNoIsolate.openDatabase(path);
    await notes.execute('PRAGMA user_version = 15');
    await notes.close();
    phone.opened.clear();
    phone.closer.clear();

    final engine = phone.engine();
    // On a slow list all of this happens before the phone has said its first
    // page.
    phone.beforeListing = (_) =>
        Future<void>.delayed(const Duration(milliseconds: 600));
    var fewest = 400;
    int? before;
    await for (final now in engine.scan()) {
      if (now.total == 0) continue;
      final shelves = await engine.shelves();
      final onShelves = shelves.fold(0, (sum, s) => sum + s.count);
      if (now.stage == ScanStage.listing) before ??= onShelves;
      final ticked = shelves.fold(0, (sum, s) => sum + s.tickedCount);
      if (ticked < fewest) fewest = ticked;
      final really = [
        for (final s in shelves)
          for (final f in await engine.findings(s.shelf, limit: 400))
            if (f.tickedInAdvance) f.item.id,
      ];
      expect(really.length, greaterThanOrEqualTo(ticked));
    }
    expect(before, 400, reason: 'they are there at once');
    expect(fewest, lessThan(400), reason: 'and get their ticks one by one');
    final end = await engine.shelves();
    expect(end.fold(0, (sum, s) => sum + s.tickedCount), 400);
    expect([...phone.opened, ...phone.closer], isEmpty);
  });

  test('without a search nobody sees an old tick after an update', () async {
    final phone = FakePhone({
      for (var id = 1; id <= 120; id++)
        id: FakeImage(words: morning, bytes: 1000 + id, pattern: id),
    });
    addTearDown(phone.throwAway);
    await phone.engine().scan().drain<void>();
    final path = '${phone.folder.path}/scan.db';
    final notes = await databaseFactoryFfiNoIsolate.openDatabase(path);
    await notes.execute('PRAGMA user_version = 15');
    await notes.close();
    final shelves = await phone.engine().shelves();
    expect(shelves.fold(0, (sum, s) => sum + s.tickedCount), 120);
  });

  test(
    'no picture is named when nobody looks, and none after the end',
    () async {
      final phone = FakePhone({
        for (var id = 1; id <= 5; id++)
          id: FakeImage(words: morning, bytes: 1000 + id, pattern: id),
      });
      addTearDown(phone.throwAway);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      final late = <String>[];
      engine.lookingAt.listen(late.add);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(late, isEmpty);
    },
  );
}

class _SlowPhotos extends FakePhotos {
  _SlowPhotos(
    super.photos, {
    required this.listingOne,
    required this.image,
    required List<String> chats,
  }) : super(albumsByTitle: {'WhatsApp': chats});

  final Duration listingOne;
  final Duration image;

  @override
  Future<List<PhotoRow>> images(
    List<String> ids,
    Map<String, int> known,
  ) async {
    await Future<void>.delayed(listingOne * ids.length);
    return super.images(ids, known);
  }

  @override
  Future<PhotoReading?> read(String id, int side, int previewSide) async {
    await Future<void>.delayed(image);
    return super.read(id, side, previewSide);
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;
}
