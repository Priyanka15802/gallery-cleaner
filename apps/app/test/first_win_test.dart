import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/scan_controller.dart';
import 'package:app/src/widgets/first_win.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/visit.dart';

/// Finds exactly what a test tells it to.
class Told extends FakeEngine {
  Told() : super(startAccess: PhotoAccess.full);

  final StreamController<ScanProgress> _steps =
      StreamController<ScanProgress>();
  Map<Shelf, int> ticked = <Shelf, int>{};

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
        count: count + 1,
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

    testWidgets('a free shelf with 50, and it stays that one', (tester) async {
      await begin(tester);
      Future<Shelf?> found(int morning, int copies) =>
          after(tester, ScanStage.reading, <Shelf, int>{
            Shelf.festivals: 900,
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

    testWidgets('after a minute the fullest free shelf from 10 on', (
      tester,
    ) async {
      await begin(tester);
      const few = <Shelf, int>{Shelf.quotes: 40, Shelf.goodMorning: 9};
      const some = <Shelf, int>{Shelf.quotes: 40, Shelf.goodMorning: 10};
      expect(await after(tester, ScanStage.reading, some), null);
      await tester.pump(const Duration(seconds: 55));
      expect(scan.firstWin, null);
      await tester.pump(const Duration(seconds: 5));
      expect(scan.firstWin?.shelf, Shelf.goodMorning);
      expect(await after(tester, ScanStage.reading, few), null);
      expect(await after(tester, ScanStage.reading, some), Shelf.goodMorning);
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

  /// Into a search of 300 images that finds five every five seconds.
  Future<PretendGallery> search(
    WidgetTester tester, {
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
      count: 300,
      startAccess: PhotoAccess.full,
      tick: tick,
    );
    await tester.pumpWidget(
      GalleryApp(engine: phone, store: FakeStore(), locale: locale),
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
    expect(proShelves, isNot(contains(shelf.shelf)));
    final count = shelf.tickedCount;
    expect(find.text(text.firstReady(text.number(count))), findsOneWidget);

    await tester.tap(button(text.firstSee));
    await tester.pumpAndSettle();
    await tester.tap(button(text.reviewMove));
    await tester.pumpAndSettle();
    await tester.tap(button(text.reviewMove).last);
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, greaterThanOrEqualTo(count));
    expect(find.text(text.doneTitle), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining(text.doneGoesOn),
      100,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.tap(button(text.backToShelves));
    await tester.pumpAndSettle();
    expect(button(text.scanStop), findsOneWidget);
    expect(find.byType(FirstWin), findsNothing);
    await finish(tester);
  });

  testWidgets('Done says nothing about a search that is over', (tester) async {
    final phone = await search(tester);
    await finish(tester);
    expect(button(text.scanStop), findsNothing);
    // Still offered, and the total stands below it.
    expect(find.byType(FirstWin), findsOneWidget);
    expect(find.text(text.scanNothingMoves), findsOneWidget);
    await tester.tap(button(text.firstSee));
    await tester.pumpAndSettle();
    await tester.tap(button(text.reviewMove));
    await tester.pumpAndSettle();
    await tester.tap(button(text.reviewMove).last);
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, greaterThan(0));
    expect(
      find.textContaining(text.doneGoesOn, skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('says how many images there are and came from chats', (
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
        final all = (await phone.imagesBySource()).values.reduce(
          (a, b) => a + b,
        );
        expect(all, 300);
        expect(
          find.text(
            platform == TargetPlatform.iOS
                ? text.firstInAll('300')
                : text.firstFromChats('300', '300'),
          ),
          findsOneWidget,
        );
        await finish(tester);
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
    expect(scan.sources, null);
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
