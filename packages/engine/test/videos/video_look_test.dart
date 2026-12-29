import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';
import 'fake_stills.dart';

final DateTime diwali = DateTime(2026, 11, 8);
const String wish = 'Good Morning\nHave a nice day';

FakeImage video({
  int bytes = 5000,
  String? content,
  String folder = whatsapp,
  int day = 1,
  DateTime? addedAt,
}) => FakeImage(
  isVideo: true,
  bytes: bytes,
  content: content,
  folder: folder,
  addedAt: addedAt ?? DateTime(2026, 6, day),
);

void main() {
  setUpAll(sqfliteFfiInit);

  (FakePhone, FakeStills) phoneWith(
    Map<int, FakeImage> images,
    Map<int, List<Scene>> scenes,
  ) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return (phone, phone.stills = FakeStills(scenes));
  }

  const kinds = <Reason>{
    Reason.greetingText,
    Reason.festivalText,
    Reason.birthdayText,
    Reason.quoteText,
  };
  Future<Map<String, Reason>> greetings(EngineApi engine) async => {
    for (final f in await (engine as VideoApi).videos())
      for (final reason in f.reasons.where(kinds.contains)) f.item.id: reason,
  };

  /// What one video that shows [scenes] is taken for.
  Future<Reason?> kindOf(List<Scene> scenes, {DateTime? addedAt}) async {
    final (phone, _) = phoneWith({1: video(addedAt: addedAt)}, {1: scenes});
    final engine = phone.engine();
    expect((await engine.scanVideos().last).stage, ScanStage.done);
    final all = await engine.videos();
    expect(all.single.tickedInAdvance, isFalse);
    return (await greetings(engine))['1'];
  }

  test('knows a greeting, a festival, a birthday wish and a saying', () async {
    expect(await kindOf([const Scene(wish)]), Reason.greetingText);
    expect(
      await kindOf([
        const Scene('Happy Diwali\nto you and your family'),
      ], addedAt: diwali),
      Reason.festivalText,
    );
    expect(await kindOf([const Scene('सुप्रभात')]), Reason.greetingText);
    expect(await kindOf([const Scene('Happy Birthday')]), Reason.birthdayText);
  });

  test('knows words that come one after the other', () async {
    expect(
      await kindOf(const [
        Scene('', isBlank: true),
        Scene('Good Morning', from: 0.08),
        Scene(wish, from: 0.45),
      ]),
      Reason.greetingText,
    );
  });

  const face = CloserLook(showsPerson: true);
  final traps = <String, List<Scene>>{
    'someone in a corner that only the second look finds': [
      const Scene(wish, closer: face),
    ],
    'someone at the end': [
      const Scene(wish),
      const Scene(wish, from: 0.95, closer: face),
    ],
    'a face at once': [
      Scene(
        wish,
        faces: [FaceBox(left: 0.4, top: 0.4, right: 0.5, bottom: 0.5)],
      ),
    ],
    'a small photo on the card, where nobody is found': [
      const Scene(wish, hasPhoto: true),
    ],
    'photos that begin with a card': [
      const Scene(wish),
      const Scene('', from: 0.3, isPhoto: true),
    ],
    'a photo between two cards, at a quarter': [
      const Scene(wish),
      const Scene(wish, from: 0.2, isPhoto: true),
      const Scene(wish, from: 0.3),
    ],
    'pictures without words that are no empty screen': [
      const Scene(wish),
      const Scene('', from: 0.6),
    ],
    'an invitation behind a wish': [
      const Scene(wish),
      const Scene(
        'You are invited\n12 November, 7 pm\nHotel Example',
        from: 0.4,
      ),
    ],
    'news behind a wish': [
      const Scene(wish),
      const Scene('BREAKING NEWS\nRain in the city today', from: 0.6),
    ],
    'a payment behind a wish': [
      const Scene(wish),
      const Scene('Paid Rs 4,500\nUPI transaction id 1234567890', from: 0.8),
    ],
    'no words at all': [const Scene('')],
    'an empty screen': [const Scene('', isBlank: true)],
    'words that are no wish': [const Scene('Annual day\nExample School')],
    'words of faith': [const Scene('Jai Shri Ram\nGood Morning')],
    'a second look that does not work': [const Scene(wish, closer: null)],
  };
  for (final MapEntry(key: what, value: scenes) in traps.entries) {
    test('is no greeting: $what', () async {
      expect(await kindOf(scenes), isNull);
    });
  }

  test('nothing is ticked, and only the words of the reason are new', () async {
    final (phone, _) = phoneWith(
      {for (var id = 1; id <= 5; id++) id: video(bytes: id * 100)},
      {
        for (var id = 1; id <= 5; id++) id: [const Scene(wish)],
      },
    );
    final engine = phone.engine();
    final states = await engine.scanVideos().toList();
    expect(states.last.stage, ScanStage.done);
    expect(states.map((s) => s.stage), contains(ScanStage.reading));
    expect(states.every((s) => s.foundCount == 0), isTrue);
    final all = await engine.videos();
    expect(all, hasLength(5));
    for (final f in all) {
      expect(f.tickedInAdvance, isFalse);
      expect(f.shelf, Shelf.notSure);
      expect(f.reasons, [Reason.receivedOnChat, Reason.greetingText]);
    }
  });

  test('opens none but those from a chat that nothing keeps safe', () async {
    final (phone, stills) = phoneWith(
      {
        1: video(folder: 'DCIM/Camera/'),
        2: video(folder: 'Movies/'),
        3: video(folder: 'Download/'),
        4: video()..isFavourite = true,
        5: video(),
        6: video(),
        7: FakeImage(words: 'Good Morning'),
      },
      {
        for (var id = 1; id <= 7; id++) id: [const Scene(wish)],
      },
    );
    final engine = phone.engine();
    await engine.keep(['5']);
    await engine.scanVideos().drain<void>();
    expect(stills.videos, [6]);
    expect((await greetings(engine)).keys, ['6']);
  });

  test(
    'looks once, also after closing the app, until a file changes',
    () async {
      final (phone, stills) = phoneWith(
        {1: video(bytes: 1), 2: video(bytes: 2)},
        {
          1: [const Scene(wish)],
          2: [const Scene('', isPhoto: true)],
        },
      );
      await phone.engine().scanVideos().drain<void>();
      expect(stills.videos, [2, 1], reason: 'the largest first');
      stills.opened.clear();
      final engine = phone.engine();
      await engine.scanVideos().drain<void>();
      expect(stills.opened, isEmpty);
      expect((await greetings(engine)).keys, ['1']);

      phone.images[1]!.changedAt = 99;
      stills.scenes[1] = [const Scene('', isPhoto: true)];
      await engine.scanVideos().drain<void>();
      expect(stills.videos, [1]);
      expect(await greetings(engine), isEmpty);
    },
  );

  test('a file that came twice is looked at once', () async {
    final (phone, stills) = phoneWith(
      {1: video(content: 'diya', day: 1), 2: video(content: 'diya', day: 2)},
      {
        for (var id = 1; id <= 2; id++) id: [const Scene(wish)],
      },
    );
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    expect(stills.videos, hasLength(1));
    expect(await greetings(engine), hasLength(2));
    // The tick is that of the copy, as before.
    final ticked = (await engine.videos()).where((f) => f.tickedInAdvance);
    expect(ticked.map((f) => f.item.id), ['2']);
    expect(ticked.single.shelf, Shelf.copies);
  });

  test('gives up on a video that never opens', () async {
    final (phone, stills) = phoneWith({1: video()}, {});
    final engine = phone.engine();
    for (var i = 0; i < 5; i++) {
      expect((await engine.scanVideos().last).stage, ScanStage.done);
    }
    expect(stills.opened.where((id) => id.endsWith('preview')), hasLength(3));
  });

  test('does without the preview', () async {
    final (phone, stills) = phoneWith(
      {1: video()},
      {
        1: [const Scene(wish)],
      },
    );
    stills.withoutPreview.add(1);
    final engine = phone.engine();
    await engine.scanVideos().drain<void>();
    expect(await greetings(engine), hasLength(1));
  });

  test('goes on where it was stopped', () async {
    final (phone, stills) = phoneWith(
      {for (var id = 1; id <= 3; id++) id: video(bytes: id)},
      {
        for (var id = 1; id <= 3; id++) id: [const Scene(wish)],
      },
    );
    final engine = phone.engine();
    stills.beforeOpening = (id) async {
      if (id == 2) await engine.cancelScan();
    };
    expect((await engine.scanVideos().last).stage, ScanStage.cancelled);
    // The one at work may still end.
    final before = (await greetings(engine)).keys;
    expect(before, contains('3'));
    expect(before, isNot(contains('1')));
    stills.beforeOpening = null;
    stills.opened.clear();
    expect((await engine.scanVideos().last).stage, ScanStage.done);
    expect(stills.videos, isNot(contains(3)));
    expect(await greetings(engine), hasLength(3));
  });

  test('waits while images are searched', () async {
    final (phone, stills) = phoneWith(
      {1: FakeImage(words: wish), 2: video()},
      {
        2: [const Scene(wish)],
      },
    );
    final engine = phone.engine();
    final hold = Completer<void>(), isReading = Completer<void>();
    phone.beforeReading = (_) {
      if (!isReading.isCompleted) isReading.complete();
      return hold.future;
    };
    final images = engine.scan().drain<void>();
    await isReading.future;
    final videos = engine.scanVideos().drain<void>();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(await engine.videos(), hasLength(1), reason: 'the list is there');
    expect(stills.opened, isEmpty);
    hold.complete();
    await images;
    await videos;
    expect(await greetings(engine), hasLength(1));
  });
}
