// C40, finding 3 in docs/input/review_app_code.md. Copy to
// apps/app/test/c40_erase_asked_once_test.dart and run with
// `flutter test test/c40_erase_asked_once_test.dart` in apps/app.
//
// "Erase this app's data" first asks the engine about the bin
// (`settings_screen.dart`, `_askToErase`), and only then shows its question.
// Nothing stops a second tap in that time. When the bin's answer is slow, as it
// is while the phone is still settling an earlier move or empty, a double tap
// puts the question up twice, one over the other. After "Erase now" in the
// first, the second still stands over the erasing screen, which takes no taps,
// and a second "Erase now" starts the erasing again while the first one runs.
import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// A phone whose bin answers only when the test says so.
class _SlowBin extends PretendGallery {
  _SlowBin()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  Completer<void>? hold;

  @override
  Future<BinState> binState() async {
    await hold?.future;
    return super.binState();
  }
}

void main() {
  testWidgets('a double tap on Erase asks once', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    final phone = _SlowBin();
    await tester.pumpWidget(
      GalleryApp(engine: phone, store: FakeStore(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(text.settingsTitle));
    await tester.pumpAndSettle();
    final erase = find.text(text.eraseTitle);
    await tester.scrollUntilVisible(
      erase,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(erase);
    await tester.pumpAndSettle();

    // The bin answers slowly. The person taps twice.
    final hold = phone.hold = Completer<void>();
    await tester.tap(erase);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(erase);
    await tester.pump(const Duration(milliseconds: 150));
    hold.complete();
    await tester.pumpAndSettle();

    expect(
      find.textContaining(text.eraseWhat),
      findsOneWidget,
      reason: 'the question about erasing everything stands twice',
    );
  });
}
