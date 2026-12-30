import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/second_reading.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_phone.dart';

/// What the scan leaves unread to finish sooner, and what it must still read.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    sqfliteFfiInit();
    final font = File('../../testdata/fonts/NotoSans-Bold.ttf');
    await (FontLoader('Noto')
          ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync()))))
        .load();
  });

  Future<Map<String, Finding>> found(RealEngine engine) async => {
    for (final shelf in Shelf.values)
      for (final finding in await engine.findings(shelf, limit: 10000))
        finding.item.id: finding,
  };

  group('the same picture again', () {
    /// Scans these images in this order, with real pixels.
    /// Those in [afterFirstLook] are opened only once the first one has had its
    /// second look, because its words are used again from then on.
    Future<(_Drawn, Map<String, Finding>)> scan(
      List<_Card> cards, {
      Set<int> afterFirstLook = const <int>{},
      ReadsAgain? readsAgain,
    }) async {
      final images = {
        for (final (i, card) in cards.indexed)
          i + 1: FakeImage(
            words: card.words,
            folder: card.folder,
            bytes: 1000 + i,
            addedAt: DateTime(2026, 6, 10, 9, 59 - i),
          ),
      };
      final phone = FakePhone(images);
      addTearDown(phone.throwAway);
      final drawn = _Drawn(cards, afterFirstLook);
      final engine = RealEngine(
        later: FakeLater(),
        phone: phone,
        images: drawn,
        readsAgain: readsAgain,
        databases: databaseFactoryFfiNoIsolate,
        loadRules: () async => readRuleBook(),
      );
      expect((await engine.scan().last).stage, ScanStage.done);
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
        options: OpenDatabaseOptions(singleInstance: false),
      );
      for (final row in await db.query('images')) {
        drawn.readings[row['id']! as String] = row['readings'] as String?;
      }
      await db.close();
      return (drawn, await found(engine));
    }

    const lines = 'Good Morning\nHave a lovely day';

    const wishes = [
      'Sweet dreams',
      'Sleep well',
      'See you',
      'Rest well',
      'Be happy',
      'Peace to all',
      'Stay blessed',
      'The moon smiles',
      'Stars are bright',
      'Tomorrow is new',
    ];

    // Two images are open at once. These come between the first one and those
    // that look like it, so that it has been read by then.
    final others = [
      _Card('Good Night\nSweet dreams', hue: 200),
      _Card('Good Night\nSleep well', hue: 260),
    ];

    test('of a greeting is read once, at any size', () async {
      // The first image gets its second look once it is saved, which is after
      // eight images at the latest. Its words are used again from then on.
      const between = 10;
      final (phone, all) = await scan(
        [
          _Card(lines),
          for (var i = 0; i < between; i++)
            _Card('Good Night\n${wishes[i]}', hue: 60.0 + 27 * i),
          _Card(lines, width: 540),
          _Card(lines, width: 1080, isRough: true),
        ],
        afterFirstLook: {between + 2, between + 3},
      );
      expect(phone.read..sort(), [for (var i = 1; i <= between + 1; i++) i]);
      expect(phone.closer..sort(), [
        for (var i = 1; i <= between + 3; i++) i,
      ], reason: 'a larger copy may show people, so each gets its close look');
      for (final id in ['1', '${between + 2}', '${between + 3}']) {
        expect(all[id]!.shelf, Shelf.goodMorning, reason: id);
      }
      expect(all['${between + 2}']!.tickedInAdvance, isTrue);
    });

    test(
      'of a card that a second reading ticked has all readings too',
      () async {
        const broken = 'Gx0d Mxrn1ng\nHxve a lxv';
        const between = 10;
        final (phone, all) = await scan(
          [
            _Card(broken),
            for (var i = 0; i < between; i++)
              _Card('Good Night\n${wishes[i]}', hue: 60.0 + 27 * i),
            _Card(broken, width: 540),
          ],
          afterFirstLook: {between + 2},
          readsAgain: _ReadsAgain(lines),
        );
        const copy = between + 2;
        expect(phone.read, isNot(contains(copy)));
        // The other one is the copy that stays.
        expect(all['1']!.tickedInAdvance, isTrue);
        expect(all['$copy']!.shelf, Shelf.goodMorning);
        expect(phone.readings['1'], contains('Mxrn1ng'));
        expect(phone.readings['$copy'], phone.readings['1']);
        expect(phone.readings['2'], isNull);
      },
    );

    for (final added in [
      'Ravi',
      'from the Sharma family',
      'Meet at 6 pm',
      'Rs 1,240 due',
    ]) {
      test('with "$added" on it is read', () async {
        final (phone, _) = await scan([
          _Card(lines),
          ...others,
          _Card(lines, small: added),
        ]);
        expect(phone.read, contains(4));
      });
    }

    test('two cards with other names on them are both read', () async {
      final (phone, _) = await scan([
        _Card(lines, small: 'Ravi'),
        ...others,
        _Card(lines, small: 'Sunita'),
      ]);
      expect(phone.read, containsAll([1, 4]));
    });

    test('two birthdays with other names are never ticked', () async {
      final (phone, all) = await scan([
        _Card('Happy Birthday'),
        ...others,
        _Card('Happy Birthday', small: 'Ravi'),
        _Card('Happy Birthday', small: 'Sunita'),
      ]);
      expect(phone.read, containsAll([1, 4, 5]));
      expect(all['1']!.tickedInAdvance, isTrue);
      expect(all['4']!.tickedInAdvance, isFalse);
      expect(all['5']!.tickedInAdvance, isFalse);
    });

    test('two bills from one shop are both read, and safe', () async {
      const bill = 'Tax Invoice\nSharma Stores\nTotal';
      final (phone, all) = await scan([
        _Card(bill, small: 'Rs 1,240'),
        ...others,
        _Card(bill, small: 'Rs 1,340'),
        // The same file saved anew. Even then nothing is taken from the first.
        _Card(bill, small: 'Rs 1,240', width: 540),
      ]);
      expect(phone.read, containsAll([1, 4, 5]));
      for (final id in ['1', '4', '5']) {
        expect(all[id]!.guards, contains(Guard.bill));
        expect(all[id]!.tickedInAdvance, isFalse);
      }
    });

    test('two screenshots of one app are both read', () async {
      const folder = 'Pictures/Screenshots/';
      final (phone, all) = await scan([
        _Card('My notes\nBuy milk', folder: folder),
        ...others,
        _Card('My notes\nBuy rice', folder: folder),
      ]);
      expect(phone.read, containsAll([1, 4]));
      expect(all['1']?.tickedInAdvance ?? false, isFalse);
      expect(all['4']?.tickedInAdvance ?? false, isFalse);
    });
  });

  group('of a paper', () {
    Future<(FakePhone, Map<String, Finding>)> scan(FakeImage image) async {
      final phone = FakePhone({1: image});
      addTearDown(phone.throwAway);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      return (phone, await found(engine));
    }

    const lines =
        'Hill View School\nReceipt no 12\nTotal Rs 200\nPaid\n'
        'Thank you\nPlease keep it\nGood morning';

    test('only the upper part is read', () async {
      final (phone, all) = await scan(FakeImage(words: lines, isPage: true));
      final (_, top, bottom) = phone.parts.single;
      expect(top, 0);
      expect(bottom, inExclusiveRange(0.2, 0.6));
      expect(all['1']!.guards, [Guard.bill]);
    });

    test('that says nothing there, the look is enough', () async {
      final (phone, all) = await scan(
        FakeImage(words: 'A\nB\nC\nD\nE\nF\nG', isPage: true),
      );
      expect(phone.parts, hasLength(1));
      expect(all['1']!.guards, [Guard.document]);
    });

    test(
      'in a screenshot, the rest is read when the top says nothing',
      () async {
        final (phone, all) = await scan(
          FakeImage(
            words: 'A\nB\nC\nD\nE\nF\nTax Invoice Total Rs 200',
            isPage: true,
            folder: 'Pictures/Screenshots/',
          ),
        );
        expect(phone.parts, hasLength(2));
        expect(phone.parts.first.$3, phone.parts.last.$2, reason: 'no gap');
        expect(phone.parts.last.$3, 1);
        expect(all['1']!.guards, [Guard.bill]);
      },
    );
  });

  test('images are opened while files of equal size are compared', () async {
    final phone = FakePhone({
      1: FakeImage(words: 'Good Morning', bytes: 1),
      2: FakeImage(words: 'Good Morning', bytes: 1),
      3: FakeImage(words: 'Good Night', bytes: 3),
      4: FakeImage(words: 'Good Night', bytes: 4),
    });
    addTearDown(phone.throwAway);
    final slow = Completer<void>();
    phone.beforeHashing = (_) => slow.future;
    final engine = phone.engine();
    var openedBefore = <int>[];
    final stages = <ScanStage>[];
    await for (final now in engine.scan()) {
      if (stages.lastOrNull != now.stage) stages.add(now.stage);
      if (now.foundCount == 2 && !slow.isCompleted) {
        openedBefore = List.of(phone.opened);
        slow.complete();
      }
    }
    expect(openedBefore..sort(), [3, 4]);
    expect(phone.opened, hasLength(4), reason: 'none of them twice');
    expect(stages, [
      ScanStage.listing,
      ScanStage.copies,
      ScanStage.reading,
      ScanStage.done,
    ]);
    expect((await found(engine)).length, 4);
  });

  test(
    'a hot phone rests meanwhile, and the comparison is not held up',
    () async {
      final phone = FakePhone({
        for (var id = 1; id <= 6; id++)
          id: FakeImage(
            words: 'Good Morning',
            bytes: id <= 2 ? 1 : 1000 + id,
            content: '$id',
          ),
      });
      addTearDown(phone.throwAway);
      phone.condition.heat = 5;
      final slow = Completer<void>();
      phone.beforeHashing = (_) => slow.future;
      var rests = 0;
      final now = await phone.engine().scan().map((now) {
        if (now.rest == ScanRest.phoneIsHot && ++rests == 3) slow.complete();
        if (rests == 20) phone.condition.heat = 0;
        if (rests < 20) expect(phone.opened, isEmpty);
        return now;
      }).last;
      expect(now.stage, ScanStage.done);
      expect(rests, greaterThanOrEqualTo(20));
      expect(phone.hashed, hasLength(2));
      expect(phone.opened..sort(), [1, 2, 3, 4, 5, 6]);
    },
  );

  test('a listener that leaves meanwhile ends the comparison too', () async {
    final phone = FakePhone({
      for (var id = 1; id <= 60; id++)
        id: FakeImage(words: 'Good Morning', bytes: 1, content: '$id'),
      99: FakeImage(words: 'Good Night', bytes: 3),
    });
    addTearDown(phone.throwAway);
    phone.beforeHashing = (_) =>
        Future<void>.delayed(const Duration(milliseconds: 20));
    final engine = phone.engine();
    await engine.scan().firstWhere((now) => now.foundCount > 0);
    final hashed = phone.hashed.length;
    expect(hashed, lessThan(40));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(phone.hashed, hasLength(hashed));
    expect((await engine.scan().last).stage, ScanStage.done);
    expect(phone.opened.toSet(), hasLength(61));
  });
}

/// A drawn card: large lines, and one small one below.
class _Card {
  _Card(
    this.large, {
    this.small = '',
    this.hue = 30,
    this.width = 1080,
    this.isRough = false,
    this.folder = whatsapp,
  });

  final String large;
  final String small;
  final double hue;
  final int width;

  /// With the noise of another round of compression.
  final bool isRough;
  final String folder;

  String get words => small.isEmpty ? large : '$large\n$small';

  static const int _side = 1080;

  Future<ui.Image> _draw() async {
    final recorder = ui.PictureRecorder();
    const side = _side * 1.0;
    final canvas = ui.Canvas(recorder);
    final rect = ui.Rect.fromLTWH(0, 0, side, side);
    canvas.drawRect(
      rect,
      ui.Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          _Hue.of(hue, 0.35),
          _Hue.of(hue + 60, 0.7),
        ]),
    );
    void write(String text, double size, double top) {
      final builder =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(fontFamily: 'Noto', fontSize: size * side),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xff101010)))
            ..addText(text);
      final paragraph = builder.build()
        ..layout(ui.ParagraphConstraints(width: side * 0.9));
      canvas.drawParagraph(paragraph, ui.Offset(side * 0.06, side * top));
    }

    write(large, 0.09, 0.1);
    // As small as a name in the corner of a card.
    if (small.isNotEmpty) write(small, 0.03, 0.85);
    if (isRough) {
      for (var i = 0; i < 400; i++) {
        canvas.drawRect(
          ui.Rect.fromLTWH(
            (i * 97 % _side).toDouble(),
            (i * 211 % _side).toDouble(),
            8,
            8,
          ),
          ui.Paint()..color = const ui.Color(0x08ffffff),
        );
      }
    }
    return recorder.endRecording().toImage(_side, _side);
  }

  Future<ui.Image> _resize(ui.Image image, int side) {
    final recorder = ui.PictureRecorder();
    final from = ui.Rect.fromLTWH(0, 0, image.width * 1.0, image.width * 1.0);
    ui.Canvas(recorder).drawImageRect(
      image,
      from,
      ui.Rect.fromLTWH(0, 0, side * 1.0, side * 1.0),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    return recorder.endRecording().toImage(side, side);
  }

  Future<SafetyRow> open() async {
    // Sent at its own size first, then made small by the phone.
    final small = await _resize(await _resize(await _draw(), width), 256);
    final pixels = (await small.toByteData())!;
    return SafetyRow(
      isFavourite: false,
      cameraMake: null,
      cameraModel: null,
      hasExposure: false,
      faces: <FaceBox>[],
      previewWidth: 256,
      previewHeight: 256,
      previewRgba: Uint8List.fromList(pixels.buffer.asUint8List()),
    );
  }
}

abstract final class _Hue {
  /// A simple mix, only so that cards differ.
  static ui.Color of(double hue, double light) {
    final h = (hue % 360) / 60;
    double channel(double at) {
      final d = ((h - at) % 6 - 3).abs() - 1;
      return light * 0.6 + 0.4 * d.clamp(0, 1);
    }

    return ui.Color.from(
      alpha: 1,
      red: channel(0),
      green: channel(2),
      blue: channel(4),
    );
  }
}

/// Reads the same words on every card.
class _ReadsAgain implements ReadsAgain {
  _ReadsAgain(this.text);

  final String text;

  @override
  List<Future<AgainWords?> Function()> readingsOf(String id) => [
    () async => (text: text, seesUnread: false, hasUnread: false),
  ];
}

class _Drawn implements ImageSource {
  _Drawn(this.cards, this.afterFirstLook);

  final List<_Card> cards;
  final Set<int> afterFirstLook;
  final Completer<void> _firstLook = Completer<void>();
  final List<int> read = <int>[];
  final List<int> closer = <int>[];

  /// Every reading that was saved of an image with a second one.
  final Map<String, String?> readings = <String, String?>{};

  @override
  Future<String?> contentKey(String id) async => id;

  @override
  Future<OpenedImage?> open(String id) async {
    if (afterFirstLook.contains(int.parse(id))) {
      await _firstLook.future;
      // The scan saves the look before it uses the words again.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    return OpenedImage(row: await cards[int.parse(id) - 1].open());
  }

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async {
    read.add(int.parse(id));
    return (
      text: part(cards[int.parse(id) - 1].words, '\n', top, bottom),
      seesUnread: false,
    );
  }

  @override
  Future<CloserLook?> lookCloser(String id) async {
    closer.add(int.parse(id));
    if (id == '1' && !_firstLook.isCompleted) _firstLook.complete();
    return const CloserLook();
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;
}
