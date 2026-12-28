import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// A phone that takes its time to empty the bin.
class _SlowPhone extends PretendGallery {
  _SlowPhone()
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  final Completer<void> ready = Completer<void>();

  @override
  Future<BinResult> emptyBin() async {
    await ready.future;
    return super.emptyBin();
  }
}

/// Leaving the bin before the phone has answered (A49, blind taps).
void main() {
  testWidgets('leaving while the bin is being emptied is no error', (
    tester,
  ) async {
    final text = await AppText.delegate.load(const Locale('en'));
    final phone = _SlowPhone();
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
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed('/bin').ignore();
    await tester.pumpAndSettle();

    final empty = find.widgetWithText(KitButton, text.binEmptyNow);
    await tester.ensureVisible(empty);
    await tester.pumpAndSettle();
    await tester.tap(empty);
    await tester.pump();
    navigator.pop();
    // Not pumpAndSettle: the button may still show that it is busy.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(empty, findsNothing);

    phone.ready.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // The images are deleted as asked, and the notes know it.
    expect((await phone.binState()).count, 0);
    expect(await BinLog(notes).ids(), isEmpty);
  });
}
