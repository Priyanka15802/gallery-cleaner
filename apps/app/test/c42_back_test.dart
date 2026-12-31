import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/phone_tired.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/visit.dart' show loadFonts;

/// C42 (3): images brought back come out of a lens turning the other way and
/// fly up into the gallery. The words are there at once.
void main() {
  // With the test's wide letters only the first row would fit.
  setUpAll(loadFonts);

  late AppText text;
  late PretendGallery phone;

  Future<void> toTheBin(WidgetTester tester, {required bool tired}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PhoneTired.phone,
      (call) async => tired,
    );
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    phone = PretendGallery(
      count: 300,
      startAccess: PhotoAccess.full,
      tick: Duration.zero,
    );
    final notes = MemoryNotes();
    await tester.pumpWidget(
      GalleryApp(
        engine: phone,
        store: FakeStore(),
        notes: notes,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
    final found = await phone.findings(Shelf.goodMorning, limit: 6);
    final ids = <String>[for (final f in found) f.item.id];
    await phone.moveToBin(ids);
    await BinLog(notes).answered(moved: ids, notMoved: const <String>[]);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/bin')
        .ignore();
    await tester.pumpAndSettle();
    expect(find.byType(ImageTile), findsNWidgets(6));
    await tester.tap(find.widgetWithText(KitButton, text.binRestoreAll));
  }

  testWidgets('out of the lens and up, beside the words', (tester) async {
    await toTheBin(tester, tired: false);
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    expect(find.byType(KitLensFlight), findsOneWidget);
    expect(
      tester.widget<KitLensFlight>(find.byType(KitLensFlight)).out,
      isTrue,
    );
    expect(find.byType(ImageTile), findsNothing, reason: 'left the grid');
    expect(find.text(text.binRestored(6, text.number(6))), findsOneWidget);
    for (var i = 0; i < 70; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(KitLensFlight), findsNothing);
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, 0);
  });

  testWidgets('a tired phone brings them back as before', (tester) async {
    await toTheBin(tester, tired: true);
    await tester.pump();
    await tester.pump();
    expect(find.byType(KitLensFlight), findsNothing);
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, 0);
  });
}
