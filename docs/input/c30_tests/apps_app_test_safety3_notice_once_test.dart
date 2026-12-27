// Track C, task C30, finding 5 in docs/input/safety3.md. Fails on main of
// 27 December 2026 (638f528). Copy it to
// apps/app/test/safety3_notice_once_test.dart.
//
// `SearchNoticeApi` (packages/contracts/lib/src/search_notice_api.dart)
// promises one notice "once for that search, and not while the app is open",
// and the policy says "It comes once for that search". But `FakeReminders`
// (fake_reminders.dart:13 and :36-54) keeps the person's tap for ever: after
// that search has finished with the app open, the next search, on another day,
// says "Still looking. We'll tell you when it's done." although nobody tapped
// for it. The app never says `dontTell()` when a search ends, so it shows
// whatever the engine keeps (search_notice_controller.dart:46-57). This test
// passes once either the contract's pretend side forgets the tap when its
// search ends, or the app does.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

const Duration _tick = Duration(seconds: 5);

void main() {
  testWidgets('a tap on "Tell me when it\'s done" holds for that search only', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    // What the phone keeps between two openings of the app.
    final notices = FakeReminders();
    Finder button(String label) => find.widgetWithText(KitButton, label);
    Future<void> tap(String label) async {
      await tester.ensureVisible(button(label));
      await tester.pumpAndSettle();
      await tester.tap(button(label));
      await tester.pumpAndSettle();
    }

    Future<void> openAndStart() async {
      await tester.pumpWidget(
        GalleryApp(
          key: UniqueKey(),
          engine: PretendGallery(
            count: 300,
            tick: _tick,
            startAccess: PhotoAccess.full,
          ),
          store: FakeStore(),
          reminders: notices,
          notes: MemoryNotes(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await tap(text.welcomeButton);
    }

    // The first search: the person asks to be told, and it ends while the
    // app is open, so no notice comes.
    await openAndStart();
    await tap(text.noticeOffer);
    expect(find.text(text.noticeOn), findsOneWidget);
    for (var i = 0; i < 80; i++) {
      await tester.pump(_tick);
    }
    await tester.pumpAndSettle();
    expect(button(text.scanStop), findsNothing);

    // Another day, more images, a new search. Nobody has tapped for this one.
    await tester.pumpWidget(const SizedBox.shrink());
    await openAndStart();
    await tester.pump(_tick);
    await tester.pumpAndSettle();
    expect(button(text.scanStop), findsOneWidget);
    expect(find.text(text.noticeOn), findsNothing);
    expect(button(text.noticeOffer), findsOneWidget);
    expect(await notices.searchNotice(), ReminderStatus.off);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(_tick);
  });
}
