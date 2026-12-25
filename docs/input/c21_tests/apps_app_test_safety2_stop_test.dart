// Track C, task C21, finding 2 in docs/input/safety2.md. Fails on main of
// 25 December 2026 (7f55d28). Copy it to apps/app/test/safety2_stop_test.dart.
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
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

const Duration _tick = Duration(milliseconds: 100);

/// Counts every search that the app starts.
class _Phone extends PretendGallery {
  _Phone() : super(startAccess: PhotoAccess.full, tick: _tick);

  int scans = 0;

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
    await tester.pumpWidget(const SizedBox());
    await steps(80);
  });
}
