// C46, finding 2 in docs/input/safety4.md. Copy to
// apps/app/test/safety4_untick_remembered_test.dart and run with
// `flutter test test/safety4_untick_remembered_test.dart` in apps/app.
//
// The person takes the tick off one image on Good morning, goes back to the
// shelves, perhaps to look at another one while the search goes on (B65 shows
// shelves within seconds), and opens Good morning again. The tick is back, and
// Move would send that image with the others, inside a count that does not
// say so.
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import 'review_test.dart';

void main() {
  testWidgets('a tick the person took off stays off when the shelf opens again',
      (tester) async {
    final phone = Phone();
    await start(tester, phone);
    await openShelf(tester, Shelf.goodMorning);
    await toImages(tester);
    // The first image, ticked in advance. One tap takes the tick off.
    final first = find.byType(ImageTile).hitTestable().first;
    final all = await phone.findings(Shelf.goodMorning, limit: 10000);
    final ticked = all.where((f) => f.tickedInAdvance).length;
    expect(find.text(picked(ticked)), findsWidgets);
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.text(picked(ticked - 1)), findsWidgets);

    // Back to the shelves, and in again.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openShelf(tester, Shelf.goodMorning);

    // Today it shows every tick of the first time again.
    expect(find.text(picked(ticked)), findsNothing);
    expect(
      find.text(picked(ticked - 1)),
      findsWidgets,
      reason: 'the image was ticked again, although the person took it off',
    );
  });
}
