import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/scan_controller.dart';
import 'package:app/src/widgets/gallery_drawing.dart';
import 'package:app/src/widgets/first_win.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

const Duration tick = Duration(milliseconds: 100);

/// A pretend phone on which the person can change the access in the settings.
class Phone extends PretendGallery {
  Phone({
    super.answer,
    super.startAccess,
    super.count = 300,
    super.tick = Duration.zero,
  });

  /// What the person picks in the phone's settings. Null: nothing yet.
  PhotoAccess? changed;
  int settingsOpened = 0;
  int asked = 0;
  int scans = 0;
  int stops = 0;

  @override
  Future<PhotoAccess> access() async => changed ?? await super.access();

  @override
  Future<PhotoAccess> requestAccess() async {
    asked++;
    return changed ?? await super.requestAccess();
  }

  @override
  Future<void> openSystemSettings() async => settingsOpened++;

  @override
  Stream<ScanProgress> scan({bool fresh = false}) {
    scans++;
    return super.scan(fresh: fresh);
  }

  @override
  Future<void> cancelScan() {
    stops++;
    return super.cancelScan();
  }
}

late AppText text;

Future<void> open(
  WidgetTester tester,
  EngineApi engine, {
  Locale locale = const Locale('en'),
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(locale);
  await tester.pumpWidget(
    GalleryApp(
      engine: engine,
      store: FakeStore(),
      locale: locale,
      now: () => DateTime(2026, 12, 28),
    ),
  );
  await tester.pumpAndSettle();
}

Finder button(String label) => find.widgetWithText(KitButton, label);

Future<void> press(WidgetTester tester, String label) async {
  await tester.ensureVisible(button(label));
  await tester.pumpAndSettle();
  await tester.tap(button(label));
  await tester.pumpAndSettle();
}

/// To the permission screen, and through the phone's question.
Future<void> answerQuestion(WidgetTester tester, Phone phone) async {
  await open(tester, phone);
  await press(tester, text.welcomeButton);
  expect(find.text(text.permissionWhy), findsOneWidget);
  await press(tester, text.permissionButton);
}

Future<void> comeBackWith(
  WidgetTester tester,
  Phone phone,
  PhotoAccess access,
) async {
  phone.changed = access;
  for (final state in <AppLifecycleState>[
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

/// From Welcome into a scan that takes about 6 seconds, stopped at [steps].
Future<void> scanFor(WidgetTester tester, Phone phone, int steps) async {
  await open(tester, phone);
  await tester.tap(button(text.welcomeButton));
  await pumpSteps(tester, steps);
}

Future<void> pumpSteps(WidgetTester tester, int steps) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(tick);
  }
}

Phone slowPhone({PhotoAccess access = PhotoAccess.full}) =>
    Phone(startAccess: access, tick: tick);

void main() {
  testWidgets('Start works while the drawing on Welcome still moves', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: Phone(),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(GalleryDrawing), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
    expect(find.text(text.permissionButton), findsOneWidget);
  });

  for (final drawing in const <Widget>[GalleryDrawing(), PhotosStayDrawing()]) {
    testWidgets('$drawing keeps its size, and stands still when asked', (
      tester,
    ) async {
      Widget page({required bool still}) => MediaQuery(
        key: ValueKey<bool>(still),
        data: MediaQueryData(disableAnimations: still),
        child: MaterialApp(
          home: Align(alignment: Alignment.topLeft, child: drawing),
        ),
      );
      Size size() => tester.getSize(find.byWidget(drawing));

      await tester.pumpWidget(page(still: false));
      final atFirst = size();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(size(), atFirst);

      await tester.pumpWidget(page(still: true));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(size(), atFirst);
    });
  }

  group('the five permission answers', () {
    testWidgets('not asked: says why before the phone asks', (tester) async {
      final phone = Phone();
      await open(tester, phone);
      await press(tester, text.welcomeButton);
      expect(find.text(text.permissionWhy), findsOneWidget);
      expect(find.text(text.permissionNext), findsOneWidget);
      expect(find.text(text.permissionNoInternet), findsOneWidget);
      expect(phone.asked, 0);
      expect(button(text.permissionButton), findsOneWidget);
      // Room below the button, also on a phone without a system bar there.
      expect(tester.getBottomLeft(button(text.permissionButton)).dy, 740 - 24);
    });

    testWidgets('all photos: the scan starts by itself', (tester) async {
      final phone = Phone();
      await answerQuestion(tester, phone);
      expect(find.text(text.shelvesTitle), findsOneWidget);
      expect(phone.scans, 1);
      expect(find.text(text.scanSelectedNote), findsNothing);
    });

    testWidgets('some photos: look through those, or allow all', (
      tester,
    ) async {
      final phone = Phone(answer: PhotoAccess.selectedOnly);
      await answerQuestion(tester, phone);
      expect(find.text(text.permissionSelected), findsOneWidget);
      expect(phone.scans, 0);
      await press(tester, text.permissionAllowAll);
      expect(phone.settingsOpened, 1);
      await press(tester, text.permissionUseSelected);
      expect(phone.scans, 1);
      expect(find.text(text.scanSelectedNote), findsOneWidget);
    });

    testWidgets('refused: can be asked again', (tester) async {
      final phone = Phone(answer: PhotoAccess.denied);
      await answerQuestion(tester, phone);
      expect(find.text(text.permissionDenied), findsOneWidget);
      expect(phone.scans, 0);
      phone.changed = PhotoAccess.full;
      await press(tester, text.permissionAskAgain);
      expect(phone.asked, 2);
      expect(find.text(text.shelvesTitle), findsOneWidget);
    });

    testWidgets('no answer from the phone: Continue asks again', (
      tester,
    ) async {
      final phone = Phone(answer: PhotoAccess.notAsked);
      await answerQuestion(tester, phone);
      expect(phone.scans, 0);
      phone.changed = PhotoAccess.full;
      await press(tester, text.permissionButton);
      expect(phone.asked, 2);
      expect(find.text(text.shelvesTitle), findsOneWidget);
    });

    testWidgets('blocked: the settings, and on by itself after them', (
      tester,
    ) async {
      final phone = Phone(answer: PhotoAccess.blocked);
      await answerQuestion(tester, phone);
      expect(find.text(text.permissionBlocked), findsOneWidget);
      expect(button(text.permissionAskAgain), findsNothing);
      await press(tester, text.permissionOpenSettings);
      expect(phone.settingsOpened, 1);

      await comeBackWith(tester, phone, PhotoAccess.blocked);
      expect(find.text(text.permissionBlocked), findsOneWidget);
      await comeBackWith(tester, phone, PhotoAccess.full);
      expect(find.text(text.shelvesTitle), findsOneWidget);
    });
  });

  group('access that changes later', () {
    testWidgets('taken away: goes back to asking', (tester) async {
      final phone = Phone(startAccess: PhotoAccess.full);
      await open(tester, phone);
      await press(tester, text.welcomeButton);
      await comeBackWith(tester, phone, PhotoAccess.blocked);
      expect(find.text(text.permissionBlocked), findsOneWidget);
    });

    testWidgets('from some photos to all: looks again', (tester) async {
      final phone = Phone(startAccess: PhotoAccess.selectedOnly);
      await open(tester, phone);
      await press(tester, text.welcomeButton);
      expect(phone.scans, 1);
      await comeBackWith(tester, phone, PhotoAccess.full);
      expect(phone.scans, 2);
      expect(find.text(text.scanSelectedNote), findsNothing);
    });
  });

  group('the scan', () {
    testWidgets('shelves appear and open before it ends', (tester) async {
      await scanFor(tester, slowPhone(), 20);
      expect(button(text.scanStop), findsOneWidget);
      expect(find.byType(ShelfTile), findsWidgets);

      final shelf = find.byType(ShelfTile).first;
      await tester.ensureVisible(shelf);
      await tester.pump();
      await tester.tap(shelf);
      await pumpSteps(tester, 6);
      expect(moveButton(text), findsOneWidget);
      await pumpSteps(tester, 70);
    });

    testWidgets('closing the app is not Stop, so it can go on later', (
      tester,
    ) async {
      final phone = slowPhone();
      await scanFor(tester, phone, 20);
      await tester.pumpWidget(const SizedBox());
      await pumpSteps(tester, 5);
      expect(phone.stops, 0);
      // The engine no longer works for the app, or a timer would be left here.
    });

    testWidgets('is cancelled, then continues where it stopped', (
      tester,
    ) async {
      final phone = slowPhone();
      await scanFor(tester, phone, 25);
      await tester.ensureVisible(button(text.scanStop));
      await tester.pump();
      await tester.tap(button(text.scanStop));
      await tester.pumpAndSettle();
      expect(find.text(text.scanStopped), findsOneWidget);
      expect(find.byType(ShelfTile), findsWidgets);
      final found = (await phone.shelves()).fold(0, (n, s) => n + s.count);
      expect(found, inExclusiveRange(0, 300));

      await tester.ensureVisible(button(text.scanContinue));
      await tester.pump();
      await tester.tap(button(text.scanContinue));
      await tester.pump();
      await tester.pump();
      expect(find.text(text.scanStopped), findsNothing);
      expect(button(text.scanStop), findsOneWidget);
      expect(
        find.textContaining(text.scanProgress('$found', '300')),
        findsOneWidget,
      );

      await pumpSteps(tester, 70);
      await tester.pumpAndSettle();
      expect((await phone.shelves()).fold(0, (n, s) => n + s.count), 300);
      expect(find.byType(KitProgress), findsNothing);
      expect(find.text(text.scanNothingMoves), findsOneWidget);
      expect(find.byType(FirstWin), findsOneWidget);
    });

    testWidgets('leaving and coming back does not start a second one', (
      tester,
    ) async {
      final phone = slowPhone();
      await scanFor(tester, phone, 10);
      await tester.tap(find.byTooltip(text.settingsTitle));
      await pumpSteps(tester, 6);
      await tester.pageBack();
      await pumpSteps(tester, 80);
      expect(phone.scans, 1);
    });

    testWidgets('that fails can be tried again', (tester) async {
      final phone = _FailsOnce();
      await open(tester, phone);
      await press(tester, text.welcomeButton);
      expect(find.text(text.scanFailed), findsOneWidget);
      await press(tester, text.tryAgain);
      expect(find.text(text.scanFailed), findsNothing);
      expect(find.byType(ShelfTile), findsWidgets);
    });
  });

  group('the reveal', () {
    testWidgets(
      'shows the measured count and size, and one way to look through all of it',
      (tester) async {
        final phone = Phone(startAccess: PhotoAccess.full);
        await open(tester, phone);
        await press(tester, text.welcomeButton);
        final shelves = await phone.shelves();
        final count = shelves.fold(0, (n, s) => n + s.tickedCount);
        final bytes = shelves.fold(0, (n, s) => n + s.tickedBytes);
        expect(find.text(text.number(count)), findsOneWidget);
        expect(
          find.text(text.scanPicked(count, text.size(bytes))),
          findsOneWidget,
        );
        // It says nothing about moving, because without Pro only some move.
        expect(
          tester.widget<KitButton>(find.byType(KitButton)).label,
          text.allSee(text.number(count)),
        );
        // Every shelf, then one list with what is not a shelf.
        expect(find.byType(ShelfTile), findsNWidgets(shelves.length));
        final tiles = tester.widgetList<ShelfTile>(find.byType(ShelfTile));
        expect(tiles.last.title, text.shelfProtected);
        expect(
          <String>[
            for (final row in tester.widgetList<MoreRow>(find.byType(MoreRow)))
              row.title,
          ],
          <String>[
            text.spaceTitle,
            text.postersTitle,
            text.newsTitle,
            text.yearTitle('2026'),
            text.videosTitle,
            text.screenshotsTitle,
            text.alikeTitle,
            text.blurredTitle,
          ],
        );
      },
    );

    for (final access in <PhotoAccess>[
      PhotoAccess.full,
      PhotoAccess.selectedOnly,
    ]) {
      testWidgets('is calm when nothing is found, ${access.name}', (
        tester,
      ) async {
        await open(tester, Phone(count: 0, startAccess: access));
        await press(tester, text.welcomeButton);
        expect(
          find.text(
            access == PhotoAccess.full
                ? text.nothingFound
                : text.nothingFoundSelected,
          ),
          findsOneWidget,
        );
      });
    }
  });

  test('shelves keep their place during a scan, largest first after', () async {
    final engine = _Shelves();
    final scan = ScanController(engine, MemoryNotes());
    addTearDown(scan.dispose);
    List<Shelf> order() => <Shelf>[for (final s in scan.shelves) s.shelf];

    scan.start();
    // What is kept safe never leads the list, so it waits for another shelf.
    engine.now = <Shelf>[Shelf.protected];
    await scan.refresh();
    expect(order(), isEmpty);

    engine.now = <Shelf>[Shelf.protected, Shelf.copies];
    await scan.refresh();
    expect(order(), <Shelf>[Shelf.copies, Shelf.protected]);

    engine.now = <Shelf>[Shelf.quotes, Shelf.protected, Shelf.copies];
    await scan.refresh();
    expect(order(), <Shelf>[Shelf.copies, Shelf.protected, Shelf.quotes]);

    await scan.stop();
    while (scan.isRunning) {
      await Future<void>.delayed(Duration.zero);
    }
    await scan.refresh();
    expect(order(), <Shelf>[Shelf.quotes, Shelf.copies, Shelf.protected]);
  });

  for (final language in <String>['en', 'hi', 'mr']) {
    testWidgets('nothing is cut off at double text size in $language', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final access in PhotoAccess.values) {
        await tester.pumpWidget(const SizedBox());
        await open(
          tester,
          Phone(startAccess: access),
          locale: Locale(language),
        );
        await press(tester, text.welcomeButton);
        expect(tester.takeException(), isNull, reason: access.name);
      }
    });
  }
}

class _FailsOnce extends Phone {
  _FailsOnce() : super(startAccess: PhotoAccess.full);

  @override
  Stream<ScanProgress> scan({bool fresh = false}) => scans++ == 0
      ? Stream<ScanProgress>.error(StateError('no photos'))
      : super.scan(fresh: fresh);
}

/// Finds exactly the shelves it is told to.
class _Shelves extends FakeEngine {
  _Shelves() : super(startAccess: PhotoAccess.full);

  List<Shelf> now = const <Shelf>[];

  @override
  Future<List<ShelfSummary>> shelves() async => <ShelfSummary>[
    for (final shelf in now)
      ShelfSummary(
        shelf: shelf,
        count: 1,
        bytes: 1,
        tickedCount: 0,
        tickedBytes: 0,
        coverIds: const <String>[],
      ),
  ];
}
