import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/scan_controller.dart';
import 'package:app/src/widgets/screen_on.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

const Duration tick = Duration(milliseconds: 100);

/// Cannot say what is on the shelves.
class BrokenPhone extends PretendGallery {
  BrokenPhone()
    : super(count: 20, startAccess: PhotoAccess.full, tick: Duration.zero);

  @override
  Future<List<ShelfSummary>> shelves() =>
      Future<List<ShelfSummary>>.error(const FormatException());
}

void main() {
  late AppText text;
  late PretendGallery phone;

  /// What the app asked of the phone, in order.
  late List<Object?> asked;

  Future<void> steps(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(tick);
    }
  }

  Finder button(String label) => find.widgetWithText(KitButton, label);

  /// Into a search that takes about 6 seconds.
  Future<void> search(WidgetTester tester) async {
    asked = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      ScreenOn.phone,
      (call) async {
        expect(call.method, 'keepOn');
        asked.add(call.arguments);
        return null;
      },
    );
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: phone = PretendGallery(
          count: 300,
          startAccess: PhotoAccess.full,
          tick: tick,
        ),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    expect(asked, isEmpty);
    await tester.tap(button(text.welcomeButton));
    await steps(tester, 15);
    expect(asked, <bool>[true]);
  }

  testWidgets('the screen stays on until the search ends', (tester) async {
    await search(tester);
    await steps(tester, 80);
    expect(button(text.scanStop), findsNothing);
    expect(asked, <bool>[true, false]);
  });

  testWidgets('Stop lets go, Continue holds it again', (tester) async {
    await search(tester);
    await tester.ensureVisible(button(text.scanStop));
    await tester.pump();
    await tester.tap(button(text.scanStop));
    await tester.pumpAndSettle();
    expect(asked, <bool>[true, false]);
    await tester.ensureVisible(button(text.scanContinue));
    await tester.pump();
    await tester.tap(button(text.scanContinue));
    await steps(tester, 5);
    expect(asked, <bool>[true, false, true]);
    await steps(tester, 80);
    expect(asked, <bool>[true, false, true, false]);
  });

  void become(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  testWidgets('a rest lets go, and the search going on holds it again', (
    tester,
  ) async {
    await search(tester);
    for (final rest in ScanRest.values) {
      asked.clear();
      phone.rest = rest;
      await steps(tester, 5);
      expect(asked, <bool>[false]);
      phone.rest = null;
      await steps(tester, 5);
      expect(asked, <bool>[false, true]);
    }
    await steps(tester, 80);
    expect(asked.last, false);
  });

  testWidgets('a rest that ends while the screen is dark holds it only once '
      'the person is back', (tester) async {
    await search(tester);
    phone.rest = ScanRest.phoneIsHot;
    await steps(tester, 5);
    become(tester, <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    phone.rest = null;
    await steps(tester, 5);
    expect(asked, <bool>[true, false]);
    become(tester, <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await steps(tester, 5);
    expect(asked, <bool>[true, false, true]);
    await steps(tester, 80);
    expect(find.text(text.scanStop), findsNothing);
    expect(asked.last, false);
  });

  testWidgets('leaving the app lets go, coming back holds it again', (
    tester,
  ) async {
    await search(tester);
    // A pulled-down notification is not leaving.
    become(tester, <AppLifecycleState>[AppLifecycleState.inactive]);
    await tester.pump();
    expect(asked, <bool>[true]);
    become(tester, <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await tester.pump();
    expect(asked, <bool>[true, false]);
    become(tester, <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await steps(tester, 2);
    expect(asked, <bool>[true, false, true]);
    await steps(tester, 80);
    expect(asked.last, false);
  });

  testWidgets('another screen on top lets go', (tester) async {
    await search(tester);
    await tester.tap(find.byTooltip(text.settingsTitle));
    await steps(tester, 5);
    expect(asked, <bool>[true, false]);
    await tester.pageBack();
    await steps(tester, 5);
    expect(asked, <bool>[true, false, true]);
    await steps(tester, 80);
    expect(asked.last, false);
  });

  testWidgets('closing the app lets go', (tester) async {
    await search(tester);
    await tester.pumpWidget(const SizedBox());
    expect(asked, <bool>[true, false]);
    await steps(tester, 5);
  });

  test('the end of a search is told when shelves cannot be read', () async {
    final told = <bool>[];
    await runZonedGuarded(() async {
      final scan = ScanController(BrokenPhone(), MemoryNotes());
      scan
        ..addListener(() => told.add(scan.isRunning))
        ..start();
      while (scan.isRunning) {
        await Future<void>.delayed(Duration.zero);
      }
      await Future<void>.delayed(Duration.zero);
    }, (error, _) => expect(error, isA<FormatException>()));
    expect(told.first, true);
    expect(told.last, false);
  });
}
