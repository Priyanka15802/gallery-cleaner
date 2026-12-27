// Track C, task C13, finding 4 in docs/input/random_use.md. Fixed in B28.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/app_settings.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/visit.dart';

/// The phone's box stays open after the app stopped hearing from it, so the
/// app cannot say whether anything moved.
class _NoAnswer extends PretendGallery {
  _NoAnswer()
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  @override
  Future<BinResult> moveToBin(List<String> ids) async =>
      BinResult(changedIds: const <String>[], failedIds: ids, bytes: 0);
}

void main() {
  setUpAll(loadFonts);

  for (final (code, size) in <(String, Size)>[
    for (final code in languages.keys) ...<(String, Size)>[
      (code, const Size(740, 360)),
      // The smallest phone, held upright.
      (code, const Size(320, 568)),
    ],
  ]) {
    testWidgets('the message after a move stays on the screen: $code, '
        '${size.width.toInt()} by ${size.height.toInt()}', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final text = await AppText.delegate.load(Locale(code));
      await tester.pumpWidget(
        GalleryApp(
          engine: _NoAnswer(),
          store: FakeStore(),
          locale: Locale(code),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(text.welcomeButton));
      await tester.pumpAndSettle();
      final shelf = find.widgetWithText(ShelfTile, text.shelfGoodMorning);
      await tester.scrollUntilVisible(
        shelf,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(shelf);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KitButton, text.reviewMove));
      await tester.pumpAndSettle();
      final yes = find.widgetWithText(KitButton, text.reviewMove).last;
      await tester.ensureVisible(yes);
      await tester.pumpAndSettle();
      await tester.tap(yes);
      await tester.pumpAndSettle();

      // "The phone did not confirm that 90 images were moved. Any that were
      // are in the bin."
      expect(
        tester.takeException(),
        isNull,
        reason:
            'the Move bar takes so much of the height that the message is put '
            'off the screen',
      );
      final message = find.byType(SnackBar);
      expect(message, findsOneWidget);
      final box = tester.getRect(message);
      expect(box.top, greaterThanOrEqualTo(0));
      expect(box.bottom, lessThanOrEqualTo(size.height));
    });
  }
}
