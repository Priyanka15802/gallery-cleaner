import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/scan_controller.dart';
import 'package:app/src/widgets/first_win.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';
import 'support/visit.dart';

/// Finds exactly what a test tells it to.
class Told extends FakeEngine {
  Told() : super(startAccess: PhotoAccess.full);

  final StreamController<ScanProgress> _steps =
      StreamController<ScanProgress>();
  Map<Shelf, int> ticked = <Shelf, int>{};

  /// One in every shelf, unless this says otherwise.
  Map<Shelf, int> unticked = <Shelf, int>{};

  void at(ScanStage stage, Map<Shelf, int> now) {
    ticked = now;
    _steps.add(
      ScanProgress(
        stage: stage,
        done: 1,
        total: 9,
        foundCount: 0,
        foundBytes: 0,
      ),
    );
  }

  Future<void> end() => _steps.close();

  @override
  Stream<ScanProgress> scan({bool fresh = false}) => _steps.stream;

  @override
  Future<List<ShelfSummary>> shelves() async => <ShelfSummary>[
    for (final MapEntry(key: shelf, value: count) in ticked.entries)
      ShelfSummary(
        shelf: shelf,
        count: count + (unticked[shelf] ?? 1),
        bytes: count,
        tickedCount: count,
        tickedBytes: count,
        coverIds: const <String>[],
      ),
  ];
}

/// An engine without [OverviewApi]. It only says that it reads.
class _NoOverview implements EngineApi {
  @override
  Stream<ScanProgress> scan({bool fresh = false}) => Stream<ScanProgress>.value(
    const ScanProgress(
      stage: ScanStage.reading,
      done: 1,
      total: 2,
      foundCount: 0,
      foundBytes: 0,
    ),
  );

  @override
  Future<List<ShelfSummary>> shelves() async => const <ShelfSummary>[];

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

const Duration tick = Duration(seconds: 5);

/// More than what is left of the first minute.
const Duration firstWinWaitLeft = Duration(seconds: 59);

/// Lets the look at the person's own photos, after the search, come to its end.
Future<void> ownLookOver(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(tick);
  }
  await tester.pumpAndSettle();
}

void main() {
  late AppText text;

  Finder button(String label) => find.widgetWithText(KitButton, label);

  group('what is offered first', () {
    late Told phone;
    late ScanController scan;

    Future<Shelf?> after(
      WidgetTester tester,
      ScanStage stage,
      Map<Shelf, int> ticked,
    ) async {
      phone.at(stage, ticked);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      return scan.firstWin?.shelf;
    }

    Future<void> begin(WidgetTester tester, [PhoneNotes? notes]) async {
      phone = Told();
      scan = ScanController(phone, notes ?? MemoryNotes())..start();
      addTearDown(scan.dispose);
      await tester.pump();
    }

    testWidgets('the exact copies, once all are known', (tester) async {
      await begin(tester);
      const found = <Shelf, int>{Shelf.goodMorning: 20, Shelf.copies: 10};
      expect(await after(tester, ScanStage.copies, found), null);
      expect(await after(tester, ScanStage.reading, found), Shelf.copies);
      await phone.end();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a shelf with 50, and it stays that one', (tester) async {
      await begin(tester);
      Future<Shelf?> found(int morning, int copies) =>
          after(tester, ScanStage.reading, <Shelf, int>{
            Shelf.festivals: 49,
            Shelf.goodMorning: morning,
            Shelf.copies: copies,
          });
      expect(await found(49, 9), null);
      expect(await found(50, 9), Shelf.goodMorning);
      expect(await found(51, 400), Shelf.goodMorning);
      expect(scan.firstWin!.tickedCount, 51);
      await phone.end();
      await tester.pump(const Duration(seconds: 1));
      expect(scan.isRunning, isFalse);
      expect(scan.firstWin?.shelf, Shelf.goodMorning);
    });

    testWidgets('after a minute the fullest shelf from 10 on', (tester) async {
      await begin(tester);
      const few = <Shelf, int>{Shelf.quotes: 9, Shelf.goodMorning: 9};
      const some = <Shelf, int>{Shelf.quotes: 9, Shelf.goodMorning: 10};
      expect(await after(tester, ScanStage.reading, some), null);
      await tester.pump(const Duration(seconds: 55));
      expect(scan.firstWin, null);
      await tester.pump(tick * 100);
      expect(scan.firstWin?.shelf, Shelf.goodMorning);
      expect(await after(tester, ScanStage.reading, few), null);
      expect(await after(tester, ScanStage.reading, some), Shelf.goodMorning);
      await phone.end();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('with too few, after a minute the fullest shelf to see', (
      tester,
    ) async {
      await begin(tester);
      const few = <Shelf, int>{
        Shelf.festivals: 5,
        Shelf.protected: 0,
        Shelf.copies: 9,
        Shelf.notSure: 0,
      };
      phone.unticked = <Shelf, int>{Shelf.protected: 700, Shelf.notSure: 10};
      expect(await after(tester, ScanStage.reading, few), null);
      expect(scan.firstLook, null);
      await tester.pump(firstWinWaitLeft);
      expect(scan.firstWin, null);
      // Both hold ten. The first one stays until another holds more.
      expect(scan.firstLook?.shelf, Shelf.copies);
      phone.unticked[Shelf.notSure] = 11;
      expect(await after(tester, ScanStage.reading, few), null);
      expect(scan.firstLook?.shelf, Shelf.notSure);

      // Ticked ones matter more, as soon as there are enough.
      const enough = <Shelf, int>{Shelf.copies: 10, Shelf.notSure: 0};
      expect(await after(tester, ScanStage.reading, enough), Shelf.copies);
      expect(scan.firstLook, null);
      expect(await after(tester, ScanStage.reading, few), null);
      expect(scan.firstLook?.shelf, Shelf.notSure);

      await phone.end();
      await tester.pump(const Duration(seconds: 1));
      expect(scan.firstLook, null);
    });

    testWidgets('never led to images of faith, to what is kept safe, or after '
        'the first clean', (tester) async {
      await begin(tester);
      const none = <Shelf, int>{Shelf.devotional: 9, Shelf.protected: 0};
      await after(tester, ScanStage.reading, none);
      await tester.pump(firstWinWaitLeft);
      expect(scan.firstLook, null);
      const one = <Shelf, int>{Shelf.devotional: 9, Shelf.goodMorning: 0};
      await after(tester, ScanStage.reading, one);
      expect(scan.firstLook?.shelf, Shelf.goodMorning);
      await scan.firstCleanDone();
      expect(scan.firstLook, null);
      await after(tester, ScanStage.reading, one);
      expect(scan.firstLook, null);
      await phone.end();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('nothing after the first clean, also after a restart', (
      tester,
    ) async {
      final notes = MemoryNotes();
      const found = <Shelf, int>{Shelf.goodMorning: 60};
      await begin(tester, notes);
      expect(await after(tester, ScanStage.reading, found), Shelf.goodMorning);
      await scan.firstCleanDone();
      expect(await after(tester, ScanStage.reading, found), null);
      await phone.end();
      await tester.pump(const Duration(seconds: 1));

      await begin(tester, notes);
      expect(await after(tester, ScanStage.reading, found), null);
      expect(scan.beforeFirstClean, isFalse);
      await phone.end();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  /// Into a search that takes five minutes, or half of that with 30 images.
  Future<PretendGallery> search(
    WidgetTester tester, {
    int count = 300,
    double textScale = 1,
    bool still = false,
    Locale locale = const Locale('en'),
  }) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    if (still) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
    }
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    text = await AppText.delegate.load(locale);
    final phone = PretendGallery(
      count: count,
      startAccess: PhotoAccess.full,
      tick: tick,
    );
    await tester.pumpWidget(
      GalleryApp(
        engine: phone,
        store: FakeStore(),
        reminders: FakeReminders(),
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(button(text.welcomeButton));
    await tester.pumpAndSettle();
    await tester.tap(button(text.welcomeButton));
    await tester.pumpAndSettle();
    return phone;
  }

  Future<void> untilReady(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      if (tester.widget<FirstWin>(find.byType(FirstWin)).ready != null) return;
      await tester.pump(tick);
      await tester.pumpAndSettle();
    }
    fail('nothing was ever ready');
  }

  Future<void> finish(WidgetTester tester) async {
    for (var i = 0; i < 70; i++) {
      await tester.pump(tick);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('a first clean without the end of the search or Pro', (
    tester,
  ) async {
    final phone = await search(tester);
    await untilReady(tester);
    final shelf = (await phone.shelves()).firstWhere(
      (s) =>
          s.shelf ==
          tester.widget<FirstWin>(find.byType(FirstWin)).ready!.shelf,
    );
    final count = shelf.tickedCount;
    expect(find.text(text.firstReady(text.number(count))), findsOneWidget);

    await tester.tap(button(text.firstSee));
    await tester.pumpAndSettle();
    await tester.tap(moveButton(text));
    await tester.pumpAndSettle();
    await tester.tap(moveButton(text).last);
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, greaterThanOrEqualTo(count));
    expect(find.text(text.doneTitle), findsOneWidget);

    await tester.tap(button(text.backToShelves));
    await tester.pumpAndSettle();
    expect(button(text.scanStop), findsOneWidget);
    expect(find.byType(FirstWin), findsNothing);
    await finish(tester);
  });

  for (final scale in <double>[1, 2]) {
    testWidgets('few forwards: no idle button after a minute, ${scale}x', (
      tester,
    ) async {
      final said = <String>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          final event = message! as Map<Object?, Object?>;
          if (event['type'] == 'announce') {
            said.add('${(event['data']! as Map<Object?, Object?>)['message']}');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      final phone = await search(tester, count: 30, textScale: scale);
      double end() => tester.getBottomLeft(find.byType(FirstWin)).dy;
      final before = end();
      for (var i = 0; i < 12; i++) {
        await tester.pump(tick);
        await tester.pumpAndSettle();
      }
      var looks = 0;
      while (button(text.scanStop).evaluate().isNotEmpty) {
        final card = tester.widget<FirstWin>(find.byType(FirstWin));
        expect(
          tester.widget<KitButton>(button(text.firstSee)).onPressed,
          isNotNull,
        );
        expect(find.text(text.scanLooking), findsNothing);
        expect(end(), before);
        if (card.ready == null) {
          looks++;
          final count = card.look!.count;
          expect(
            find.text(text.firstLook(count, text.number(count))),
            findsOneWidget,
          );
        }
        if (looks == 1) {
          // It leads to that shelf, and back to the same card.
          await tester.ensureVisible(button(text.firstSee));
          await tester.pumpAndSettle();
          await tester.tap(button(text.firstSee));
          await tester.pumpAndSettle();
          expect(
            tester.widget<ReviewScreen>(find.byType(ReviewScreen)).shelf,
            card.look!.shelf,
          );
          await tester.pageBack();
          await tester.pumpAndSettle();
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
        }
        await tester.pump(tick);
        await tester.pumpAndSettle();
      }
      expect(looks, greaterThan(5));
      // Spoken once, not each time the number grows.
      expect(said.where((s) => s.contains('look at so far')), hasLength(1));
      expect((await phone.binState()).count, 0);
      await ownLookOver(tester);
    });
  }

  testWidgets('the first images can be cleared after the search too', (
    tester,
  ) async {
    final phone = await search(tester);
    await finish(tester);
    expect(button(text.scanStop), findsNothing);
    // Still offered, and the total stands below it.
    expect(find.byType(FirstWin), findsOneWidget);
    expect(find.text(text.scanNothingMoves), findsOneWidget);
    await tester.tap(button(text.firstSee));
    await tester.pumpAndSettle();
    await tester.tap(moveButton(text));
    await tester.pumpAndSettle();
    await tester.tap(moveButton(text).last);
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, greaterThan(0));
    await ownLookOver(tester);
  });

  testWidgets('says how much came from chats, or how many images there are', (
    tester,
  ) async {
    for (final platform in <TargetPlatform>[
      TargetPlatform.android,
      TargetPlatform.iOS,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        await tester.pumpWidget(const SizedBox());
        final phone = await search(tester);
        // Still listing.
        expect(find.text(text.firstWaiting), findsOneWidget);
        await tester.pump(tick);
        await tester.pumpAndSettle();
        final places = await phone.spaceBySource();
        final bytes = places.values.fold(0, (sum, p) => sum + p.bytes);
        expect(places.values.fold(0, (sum, p) => sum + p.count), 300);
        expect(
          find.text(
            platform == TargetPlatform.iOS
                ? text.firstInAll('300')
                : '${text.spaceChats}, ${text.size(bytes)}',
          ),
          findsOneWidget,
        );
        await finish(tester);
        await ownLookOver(tester);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }
  });

  testWidgets('says nothing of them when the engine cannot', (tester) async {
    final scan = ScanController(_NoOverview(), MemoryNotes())..start();
    addTearDown(scan.dispose);
    await tester.pump(const Duration(seconds: 1));
    expect(scan.isRunning, isFalse);
    expect(scan.places, null);
  });

  for (final scale in <double>[1, 2]) {
    testWidgets('nothing moves when the first ones are ready, ${scale}x', (
      tester,
    ) async {
      await search(tester, textScale: scale);
      expect(tester.widget<FirstWin>(find.byType(FirstWin)).ready, null);
      double end() => tester.getBottomLeft(find.byType(FirstWin)).dy;
      final before = end();
      final waiting = tester.widget<KitButton>(button(text.firstSee));
      expect(waiting.onPressed, null);
      await untilReady(tester);
      expect(end(), before);
      await finish(tester);
    });
  }

  group('with the real letters', () {
    setUpAll(loadFonts);

    for (final language in <String>['en', 'hi', 'mr']) {
      testWidgets('one shelf whole and the next begun, in $language', (
        tester,
      ) async {
        await search(tester, locale: Locale(language));
        final shelves = find.byType(ShelfTile);
        Offset stop() => tester.getTopLeft(button(text.scanStop));
        final stopAt = stop();
        double? firstAt;
        var both = 0;
        while (button(text.scanStop).evaluate().isNotEmpty) {
          expect(stop(), stopAt);
          if (shelves.evaluate().isNotEmpty) {
            expect(
              tester.getTopLeft(shelves.first).dy,
              firstAt ??= tester.getTopLeft(shelves.first).dy,
            );
          }
          if (shelves.evaluate().length > 1) {
            both++;
            expect(tester.getBottomLeft(shelves.first).dy, lessThan(740));
            final name = find.descendant(
              of: shelves.at(1),
              matching: find.byType(Text),
            );
            expect(tester.getBottomLeft(name.first).dy, lessThan(740));
          }
          await tester.pump(tick);
          await tester.pumpAndSettle();
        }
        expect(both, greaterThan(5));
        // The careful look for people, which follows a search (B75).
        await tester.pump(tick * 100);
      });
    }
  });

  testWidgets('a new find slides in, or not when motion is off', (
    tester,
  ) async {
    for (final still in <bool>[false, true]) {
      await tester.pumpWidget(const SizedBox());
      await search(tester, still: still);
      List<Key?> pictures() => <Key?>[
        for (final p
            in tester
                .widget<ShelfTile>(
                  find.widgetWithText(ShelfTile, text.shelfGoodMorning),
                )
                .pictures)
          p.key,
      ];
      while (find
              .widgetWithText(ShelfTile, text.shelfGoodMorning)
              .evaluate()
              .isEmpty ||
          pictures().length < 4) {
        await tester.pump(tick);
        await tester.pumpAndSettle();
      }
      final before = pictures();
      for (var i = 0; i < 12; i++) {
        await tester.pump(tick);
        await tester.pumpAndSettle();
      }
      expect(pictures(), still ? before : isNot(before));
      expect(pictures().toSet(), hasLength(4));
      await finish(tester);
    }
  });
}
