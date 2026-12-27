import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/space_screen.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/places.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/widgets/first_win.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/quiet_phone.dart';
import 'support/space_phone.dart';
import 'support/video_phone.dart';

/// Knows how many, not how large, as the engine before A34.
class _NoSizes implements EngineApi, OverviewApi {
  @override
  Future<Map<MediaSource, int>> imagesBySource() async => <MediaSource, int>{
    MediaSource.whatsapp: 30,
    MediaSource.camera: 1200,
  };

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

/// Before iOS 27: only the size of the screenshots is known.
class _OldIphone extends SpacePhone {
  _OldIphone() : super(videoState: PhotoAccess.notAsked);

  @override
  Future<Map<MediaSource, PlaceSummary>> spaceBySource() async =>
      const <MediaSource, PlaceSummary>{
        MediaSource.whatsapp: PlaceSummary(count: 32, bytes: 0),
        MediaSource.screenshot: PlaceSummary(count: 640, bytes: 210000000),
        MediaSource.camera: PlaceSummary(count: 1706, bytes: 0),
      };
}

class _NoBinSize extends SpacePhone {
  @override
  Future<BinState> binState() async => const BinState(
    count: 20,
    bytes: 0,
    canRestoreInApp: false,
    canEmptyInApp: false,
  );
}

/// Copies as the test says: the group of each, the newest first.
class _Copies extends FakeEngine {
  _Copies(this.groups, {this.best = const <int>{}});

  final List<String> groups;
  final Set<int> best;

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => <Finding>[
    for (final (i, group) in groups.indexed)
      Finding(
        item: MediaItem(
          id: '$i',
          source: MediaSource.whatsapp,
          bytes: 1,
          width: 1,
          height: 1,
          addedAt: DateTime(2026),
        ),
        shelf: Shelf.copies,
        confidence: 95,
        copyGroup: group,
        isBestCopy: best.contains(i),
      ),
  ].skip(offset).take(limit).toList();
}

void main() {
  late AppText text;

  Future<void> open(WidgetTester tester, EngineApi engine) async {
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        key: UniqueKey(),
        engine: engine,
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSpace(WidgetTester tester, EngineApi engine) async {
    await open(tester, engine);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/space')
        .ignore();
    await tester.pumpAndSettle();
  }

  Finder line(String words) => find.text(words, skipOffstage: false);

  testWidgets('30 greetings: the first minute has something worth a tap, and '
      'the first screen nothing new', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final phone = PretendGallery(
      count: 30,
      startAccess: PhotoAccess.full,
      tick: const Duration(seconds: 5),
    );
    await open(tester, phone);
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final all = addUp((await readPlaces(phone))!.values);
    expect(all.count, 30);
    final words = text.firstFromChatsSize('30', '30', text.size(all.bytes!));
    // In the place of the line that was there, with the button still idle.
    expect(line(words), findsOneWidget);
    expect(line(text.spaceTitle), findsNothing);
    expect(
      tester
          .widget<KitButton>(find.widgetWithText(KitButton, text.firstSee))
          .onPressed,
      isNull,
    );

    await tester.tap(find.text(words));
    await tester.pumpAndSettle();
    expect(find.byType(SpaceScreen), findsOneWidget);
    expect(line(text.spaceChats), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SpaceScreen), findsNothing);
    expect((await phone.binState()).count, 0);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    await tester.pumpAndSettle();
  });

  group('the line under the shelves', () {
    Finder row() =>
        find.widgetWithText(MoreRow, text.spaceTitle, skipOffstage: false);

    Future<void> search(
      WidgetTester tester,
      EngineApi engine, {
      PhoneNotes? notes,
    }) async {
      text = await AppText.delegate.load(const Locale('en'));
      await tester.pumpWidget(
        GalleryApp(
          key: UniqueKey(),
          engine: engine,
          store: FakeStore(),
          notes: notes ?? MemoryNotes(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      final start = find.widgetWithText(KitButton, text.welcomeButton);
      await tester.tap(start);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<String> chats(EngineApi engine) async {
      final bytes = fromChats((await readPlaces(engine))!)!.bytes!;
      return '${text.spaceChats}, ${text.size(bytes)}';
    }

    Future<void> openAndBack(WidgetTester tester) async {
      await tester.ensureVisible(row());
      await tester.pumpAndSettle();
      await tester.tap(row());
      await tester.pumpAndSettle();
      expect(find.byType(SpaceScreen), findsOneWidget);
      expect(line(text.spaceChats), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    testWidgets('opens the page before and after the first clean, with the '
        'size of now', (tester) async {
      final phone = FakeEngine(
        startAccess: PhotoAccess.full,
        tick: Duration.zero,
      );
      await search(tester, phone);
      await tester.pumpAndSettle();
      final before = await chats(phone);
      expect(
        find.descendant(of: row(), matching: line(before)),
        findsOneWidget,
      );
      // The first of the list.
      expect(
        tester
            .widget<MoreRow>(find.byType(MoreRow, skipOffstage: false).first)
            .title,
        text.spaceTitle,
      );
      await openAndBack(tester);

      final shelf = find.widgetWithText(ShelfTile, text.shelfGoodMorning);
      await tester.ensureVisible(shelf);
      await tester.pumpAndSettle();
      await tester.tap(shelf);
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.widgetWithText(KitButton, text.reviewMove).last);
        await tester.pumpAndSettle();
      }
      expect(find.text(text.doneTitle), findsOneWidget);
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .popUntil((route) => route.settings.name == '/shelves');
      await tester.pumpAndSettle();
      // Smaller, with the bin beside it, because that still takes up space.
      final after = await chats(phone);
      expect(after, isNot(before));
      final bin = await phone.binState();
      final size = text.size(bin.bytes);
      expect(
        find.descendant(
          of: row(),
          matching: line('$after\n${text.binTitle}, $size'),
        ),
        findsOneWidget,
      );
      await openAndBack(tester);

      await phone.emptyBin();
      await search(tester, phone);
      await tester.pumpAndSettle();
      expect(find.descendant(of: row(), matching: line(after)), findsOneWidget);
    });

    testWidgets('for someone who has cleaned before, once the search is over '
        'or stopped', (tester) async {
      for (final stops in <bool>[false, true]) {
        final notes = MemoryNotes();
        await notes.write('first_clean_done', 'yes');
        final phone = FakeEngine(
          count: 300,
          startAccess: PhotoAccess.full,
          tick: const Duration(milliseconds: 500),
        );
        await search(tester, phone, notes: notes);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(FirstWin), findsNothing);
        // It would move down with each new shelf.
        expect(find.widgetWithText(KitButton, text.scanStop), findsOneWidget);
        expect(row(), findsNothing);
        if (stops) {
          await tester.tap(find.widgetWithText(KitButton, text.scanStop));
        }
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        await tester.pumpAndSettle();
        expect(row(), findsOneWidget, reason: 'stopped: $stops');
        await openAndBack(tester);
      }
    });

    testWidgets('is not there for some photos, or for none', (tester) async {
      for (final phone in <EngineApi>[
        FakeEngine(startAccess: PhotoAccess.selectedOnly, tick: Duration.zero),
        QuietPhone(),
        QuietPhone(broken: true),
      ]) {
        await search(tester, phone);
        await tester.pumpAndSettle();
        expect(row(), findsNothing);
      }
    });

    testWidgets('leaves out a size that is not known', (tester) async {
      await search(tester, _OldIphone());
      await tester.pumpAndSettle();
      expect(tester.widget<MoreRow>(row()).detail, isNull);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await search(tester, SpacePhone());
        await tester.pumpAndSettle();
        expect(tester.widget<MoreRow>(row()).detail, isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  testWidgets('every place with its count and size, and nothing to tap', (
    tester,
  ) async {
    final phone = SpacePhone();
    await openSpace(tester, phone);
    final videos = (await tester.runAsync(() => readChatVideos(phone)))!;
    // Not the person's own recordings.
    expect(videos.count, lessThan((await phone.videoSummary()).count));
    for (final words in <String>[
      '27,134 images, 3.9\u00A0GB',
      '${videos.count} videos, ${text.size(videos.bytes!)}',
      '640 images, 210\u00A0MB',
      '1 image, 400\u00A0KB',
      '1,706 photos, 4.1\u00A0GB',
      text.spaceCameraNote,
      '312 images, 100\u00A0MB',
    ]) {
      expect(line(words), findsOneWidget, reason: words);
    }
    expect(
      find.descendant(
        of: find.byType(ListView),
        matching: find.byWidgetPredicate(
          (w) => w is InkWell || w is GestureDetector || w is KitButton,
        ),
      ),
      findsNothing,
    );
  });

  testWidgets('what is in the bin still takes up space, and has a line', (
    tester,
  ) async {
    Finder shown(String words) =>
        find.descendant(of: find.byType(ListView), matching: line(words));

    final phone = SpacePhone();
    await openSpace(tester, phone);
    expect(shown(text.binTitle), findsNothing);
    await tester.runAsync(() => phone.scan().drain<void>());
    final found = await phone.findings(Shelf.goodMorning, limit: 20);
    await phone.moveToBin(<String>[for (final f in found) f.item.id]);
    final bin = await phone.binState();
    await openSpace(tester, phone);
    expect(shown(text.binTitle), findsOneWidget);
    expect(
      shown(text.binHolds(20, '20', text.size(bin.bytes))),
      findsOneWidget,
    );

    // As an iPhone before iOS 27.
    await openSpace(tester, _NoBinSize());
    expect(shown(text.howBin), findsOneWidget);
    expect(find.byType(FractionallySizedBox), findsNothing);
  });

  testWidgets('no videos, and no question, before videos are allowed', (
    tester,
  ) async {
    for (final state in PhotoAccess.values) {
      if (state == PhotoAccess.full) continue;
      final phone = SpacePhone(videoState: state);
      await openSpace(tester, phone);
      expect(line(text.spaceChats), findsOneWidget);
      expect(line(text.spaceChatVideos), findsNothing, reason: state.name);
      expect((phone as VideoPhone).asked, 0);
    }
  });

  testWidgets('without sizes it shows only how many', (tester) async {
    final places = (await readPlaces(_NoSizes()))!;
    expect(places[MediaSource.whatsapp], (count: 30, bytes: null));
    expect(addUp(places.values), (count: 1230, bytes: null));
  });

  testWidgets('0 bytes of some images means that their size is not known', (
    tester,
  ) async {
    final phone = _OldIphone();
    final places = (await readPlaces(phone))!;
    expect(places[MediaSource.camera], (count: 1706, bytes: null));
    expect(addUp(places.values), (count: 2378, bytes: null));
    for (final platform in <TargetPlatform>[
      TargetPlatform.iOS,
      TargetPlatform.android,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        await openSpace(tester, phone);
        expect(line('640 images, 210\u00A0MB'), findsOneWidget);
        expect(line('1,706 photos'), findsOneWidget);
        expect(line('32 images'), findsOneWidget);
        expect(find.textContaining('KB', skipOffstage: false), findsNothing);
        // No bar, because nobody knows which one would be the longest.
        expect(
          find.byType(FractionallySizedBox, skipOffstage: false),
          findsNothing,
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }
    await openSpace(tester, SpacePhone());
    expect(
      find.byType(FractionallySizedBox, skipOffstage: false),
      findsWidgets,
    );
  });

  testWidgets('the first card leaves out a size that is not known', (
    tester,
  ) async {
    text = await AppText.delegate.load(const Locale('en'));
    final places = await readPlaces(_OldIphone());
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppText.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FirstWin(
              ready: null,
              places: places,
              pictures: const <String>[],
              onOpen: (_) {},
              onSpace: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(line(text.firstFromChats('2,378', '32')), findsOneWidget);
  });

  testWidgets('an iPhone does not say what came from chats', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await openSpace(tester, SpacePhone());
      expect(line(text.spaceChats), findsNothing);
      expect(line(text.spaceChatVideos), findsNothing);
      expect(line('27,446 images, 4.0\u00A0GB'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('says so when nothing can be read', (tester) async {
    await openSpace(tester, QuietPhone(broken: true));
    expect(find.text(text.calmNothingChanged), findsOneWidget);
    expect(find.widgetWithText(KitButton, text.tryAgain), findsOneWidget);
  });

  group('exact copies', () {
    Future<ReviewController> load(EngineApi engine) async {
      final review = ReviewController(engine, Shelf.copies);
      addTearDown(review.dispose);
      await review.load();
      return review;
    }

    test('the most repeated first, then the newest', () async {
      final review = await load(
        _Copies(
          <String>['a', 'b', 'c', 'c', 'b', 'a', 'c', 'd', 'd'],
          best: <int>{3, 4, 5, 8},
        ),
      );
      final items = review.groups.single.items;
      expect(
        <String>[for (final f in items) f.item.id],
        <String>['3', '2', '6', '5', '0', '4', '1', '8', '7'],
      );
      expect(
        <int?>[for (final f in items) review.timesHere(f)],
        <int?>[
          3, null, null, 2, null, 2, null, 2, null, //
        ],
      );
      // As before: the one that stays is never ticked.
      expect(review.tickedCount, 5);
    });

    test('nothing is shown before all are known, so nothing moves', () async {
      final review = ReviewController(
        _Copies(
          <String>[
            for (var i = 0; i < 1200; i++) 'pair-${i ~/ 2}',
            for (var i = 0; i < 9; i++) 'often',
          ],
          best: <int>{1200},
        ),
        Shelf.copies,
      );
      addTearDown(review.dispose);
      final first = <String>{};
      review.addListener(() {
        if (review.groups.isEmpty) return;
        first.add(review.groups.single.items.first.item.id);
      });
      await review.load();
      expect(first, <String>{'1200'});
      expect(review.timesHere(review.groups.single.items.first), 9);
    });

    testWidgets('the one that stays says how often it is there', (
      tester,
    ) async {
      final engine = _Copies(
        <String>['a', 'a', 'a', 'b', 'b'],
        best: <int>{0, 3},
      );
      final spoken = tester.ensureSemantics();
      await open(tester, engine);
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/review', arguments: Shelf.copies)
          .ignore();
      await tester.pumpAndSettle();
      expect(find.text('3 times'), findsOneWidget);
      expect(find.text('2 times'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('3 times')), findsOneWidget);
      spoken.dispose();
    });
  });
}
