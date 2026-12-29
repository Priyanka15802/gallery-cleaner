// C46, finding 2 in docs/input/safety4.md.
//
// The person takes the tick off one image on Good morning, goes back to the
// shelves, perhaps to look at another one while the search goes on (B65 shows
// shelves within seconds), and opens Good morning again. The tick was back, and
// Move sent that image with the others, inside a count that did not say so.
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import 'review_test.dart';

void main() {
  testWidgets(
    'a tick the person took off stays off when the shelf opens again',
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

      expect(find.text(picked(ticked)), findsNothing);
      expect(
        find.text(picked(ticked - 1)),
        findsWidgets,
        reason: 'the image was ticked again, although the person took it off',
      );
    },
  );

  group('Opening a shelf again', () {
    late Phone phone;
    late BinLog log;

    setUp(() async {
      phone = Phone();
      await phone.scan().drain<void>();
      log = BinLog(MemoryNotes());
    });

    Future<ReviewController> open() async {
      final review = ReviewController(phone, Shelf.goodMorning, binLog: log);
      addTearDown(review.dispose);
      await review.load();
      return review;
    }

    test('keeps every tick off after Untick all, until Tick all', () async {
      final first = await open();
      final ticked = first.tickedCount;
      expect(ticked, greaterThan(3));
      first.untickAll(first.groups.first);

      final second = await open();
      expect(second.tickedCount, 0);
      second.tickPicks(second.groups.first);
      expect(second.tickedCount, ticked);

      expect((await open()).tickedCount, ticked);
    });

    test('ticks an image again that the person ticked again', () async {
      final first = await open();
      final id = first.tickedIds.first;
      first.toggle(id);
      final second = await open();
      expect(second.isTicked(id), isFalse);
      second.toggle(id);

      expect((await open()).isTicked(id), isTrue);
    });

    test('Undo after Always keep leaves the tick as it was', () async {
      final first = await open();
      final id = first.tickedIds.first;
      first
        ..setTicked(id, false)
        ..tickPick(id);

      expect((await open()).isTicked(id), isTrue);
    });

    test('forgets the choice when the data of the app is erased', () async {
      final first = await open();
      final id = first.tickedIds.first;
      first.toggle(id);
      await log.clear();

      expect((await open()).isTicked(id), isTrue);
    });
  });
}
