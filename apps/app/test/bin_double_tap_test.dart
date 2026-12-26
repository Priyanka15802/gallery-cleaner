import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Bring back 1 image" becomes "Bring all back" once that one is out.
void main() {
  testWidgets('a quick second tap does not bring all images back', (
    tester,
  ) async {
    final text = await AppText.delegate.load(const Locale('en'));
    final phone = PretendGallery(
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
    await tester.ensureVisible(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ImageTile).first);
    await tester.pumpAndSettle();

    final one = find.widgetWithText(
      KitButton,
      text.binRestoreSome(1, text.number(1)),
    );
    final place = tester.getCenter(one);
    await tester.tapAt(place);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(place);
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, 5);
    // The button works again afterwards.
    await tester.tap(find.widgetWithText(KitButton, text.binRestoreAll));
    await tester.pumpAndSettle();
    expect((await phone.binState()).count, 0);
  });
}
