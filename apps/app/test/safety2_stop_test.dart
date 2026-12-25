// From Track C (C21, finding 2 in docs/input/safety2.md).
//
// The privacy policy, the website and the notes for both stores say: "after
// you tap Stop it does not go on". The engine starts the phone's search
// without the app (A19) whenever `scan()` is called, so a scan that the app
// starts by itself after Stop is one that the phone may also finish while it
// charges.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/scan_controller.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

const Duration _tick = Duration(milliseconds: 100);

/// Counts every search that the app starts.
class _Phone extends PretendGallery {
  _Phone() : super(startAccess: PhotoAccess.full, tick: _tick);

  int scans = 0;

  /// Its last image was open already.
  bool ignoresStop = false;

  @override
  Future<void> cancelScan() async {
    if (!ignoresStop) await super.cancelScan();
  }

  @override
  Stream<ScanProgress> scan({bool fresh = false}) {
    scans++;
    return super.scan(fresh: fresh);
  }
}

void main() {
  testWidgets('after Stop, opening the app again does not start the search '
      'by itself', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    final phone = _Phone();
    // What the app remembers between starts.
    final notes = MemoryNotes();
    Finder button(String label) => find.widgetWithText(KitButton, label);
    Future<void> steps(int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(_tick);
      }
    }

    Future<void> openApp() async {
      await tester.pumpWidget(
        GalleryApp(
          engine: phone,
          store: FakeStore(),
          notes: notes,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(button(text.welcomeButton));
      await steps(10);
    }

    await openApp();
    expect(phone.scans, 1);
    await tester.ensureVisible(button(text.scanStop));
    await tester.pump();
    await tester.tap(button(text.scanStop));
    await tester.pumpAndSettle();
    expect(find.text(text.scanStopped), findsOneWidget);

    // The person closes the app. A day later they open it again, for example
    // to empty the bin, and tap Start, the only way past Welcome.
    await tester.pumpWidget(const SizedBox());
    await steps(5);
    await openApp();

    expect(
      phone.scans,
      1,
      reason:
          'the stopped search goes on by itself. If the person now closes the '
          'app, the phone finishes it while it charges, although the policy '
          'says that after Stop it does not go on',
    );
    expect(find.text(text.scanStopped), findsOneWidget);
    // What was found then may be out of date, so no shelf can be opened, also
    // after a look at the bin.
    expect(find.widgetWithText(ShelfTile, text.shelfGoodMorning), findsNothing);
    await tester.tap(find.text(text.binTitle));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(phone.scans, 1);
    expect(find.widgetWithText(ShelfTile, text.shelfGoodMorning), findsNothing);

    await tester.tap(button(text.scanContinue));
    await steps(10);
    expect(phone.scans, 2);
    expect(find.text(text.scanStopped), findsNothing);
    expect(find.widgetWithText(ShelfTile, text.shelfGoodMorning), findsOne);

    // Continued, so closing the app is not Stop any more.
    await tester.pumpWidget(const SizedBox());
    await steps(5);
    await openApp();
    expect(phone.scans, 3);
    await tester.pumpWidget(const SizedBox());
    await steps(80);
  });

  group('Stop', () {
    late _Phone phone;
    late MemoryNotes notes;
    late ScanController scan;

    setUp(() {
      phone = _Phone();
      notes = MemoryNotes();
      scan = ScanController(phone, notes);
    });

    Future<void> stopIt() async {
      await scan.open();
      expect(phone.scans, 1);
      await Future<void>.delayed(_tick);
      await scan.stop();
      while (scan.isRunning) {
        await Future<void>.delayed(_tick);
      }
    }

    Future<int> scansAfterRestart() async {
      scan.dispose();
      final next = ScanController(phone, notes);
      addTearDown(next.dispose);
      final before = phone.scans;
      await next.open();
      return phone.scans - before;
    }

    test('also holds when more photos are shared', () async {
      await stopIt();
      scan.lookAgain();
      expect(scan.isRunning, isFalse);
      expect(phone.scans, 1);
      expect(await scansAfterRestart(), 0);
    });

    test('is forgotten when the app data is erased', () async {
      await stopIt();
      await scan.erase();
      expect(await scansAfterRestart(), 1);
    });

    test('is not noted by erasing during a search', () async {
      await scan.open();
      await Future<void>.delayed(_tick);
      await scan.erase();
      expect(await scansAfterRestart(), 1);
    });

    test('is forgotten when the search was over anyway', () async {
      phone.ignoresStop = true;
      await stopIt();
      expect(scan.progress!.stage, ScanStage.done);
      expect(await scansAfterRestart(), 1);
    });
  });
}
