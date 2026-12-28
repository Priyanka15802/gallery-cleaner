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

/// Found by blind taps (A49): the screen of the bin is gone before the phone has answered.
void main() {
  for (final emptying in <bool>[true, false]) {
    testWidgets(
      'leaving the bin while the phone ${emptying ? 'empties it' : 'brings images back'}',
      (tester) async {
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

        final button = find.widgetWithText(
          KitButton,
          emptying ? text.binEmptyNow : text.binRestoreAll,
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pump();
        navigator.pop();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        phone.answered.complete();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect((await phone.binState()).count, 0);
      },
    );
  }
}

/// Answers only when the test says so.
class _SlowPhone extends PretendGallery {
  _SlowPhone()
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  final Completer<void> answered = Completer<void>();

  @override
  Future<BinResult> emptyBin() async {
    await answered.future;
    return super.emptyBin();
  }

  @override
  Future<BinResult> restoreFromBin(List<String> ids) async {
    await answered.future;
    return super.restoreFromBin(ids);
  }
}
