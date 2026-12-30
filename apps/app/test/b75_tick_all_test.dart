import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/state/scan_controller.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/look_phone.dart';
import 'support/visit.dart';

/// B75: the owner said yes to "Tick all" on Take a look, but never for images
/// with a person. So it takes only those on which the careful look for people
/// has found nobody.
void main() {
  late AppText text;
  setUpAll(() async {
    await loadFonts();
    text = await AppText.delegate.load(const Locale('en'));
  });

  List<Finding> greetings(int count) => <Finding>[
    for (var i = 0; i < count; i++)
      onTakeALook(i, 75, <Reason>[Reason.greetingText]),
  ];

  Future<ReviewController> open(EngineApi phone) async {
    final review = ReviewController(phone, Shelf.notSure);
    addTearDown(review.dispose);
    await review.load();
    await pumpEventQueue();
    return review;
  }

  test('one with a person is never ticked together with others', () async {
    final phone = LookPhone(greetings(10))
      ..withSomebody.addAll(<String>['look-3', 'look-7']);
    final review = await open(phone);
    expect(review.tickedCount, 0, reason: 'never in advance');
    review.tickWhole(review.groups.single);
    expect(review.tickedCount, 8);
    expect(review.isTicked('look-3'), isFalse);
    expect(review.canTickWhole(review.groups.single), isFalse);
    // Nothing moved under the finger.
    expect(review.groups.single.items, hasLength(10));
    // The person can still choose it with a tap of its own.
    review.toggle('look-3');
    expect(review.isTicked('look-3'), isTrue);
  });

  test('while the look goes on, it takes only those that had it', () async {
    final phone = LookPhone(greetings(10))..looked.value = 0;
    final review = await open(phone);
    final group = review.groups.single;
    expect(review.isLooking, isTrue);
    expect(review.canTickWhole(group), isFalse);
    review.tickWhole(group);
    expect(review.tickedCount, 0);

    phone.looked.value = 4;
    await pumpEventQueue();
    expect(review.countInOneTap(group), 4);
    review.tickWhole(group);
    expect(review.tickedCount, 4);

    phone.looked.value = null;
    await pumpEventQueue();
    expect(review.isLooking, isFalse);
    expect(review.tickedCount, 4, reason: 'none is ticked without a tap');
    expect(review.countInOneTap(group), 6);
  });

  test('an engine that cannot look has no "Tick all" there', () async {
    final review = await open(_NoLook(greetings(10)));
    expect(review.hasTickAll, isFalse);
    review.tickWhole(review.groups.single);
    expect(review.tickedCount, 0);
  });

  test('a closed shelf no longer asks for the look', () async {
    final phone = LookPhone(greetings(10))..looked.value = 2;
    final review = ReviewController(phone, Shelf.notSure);
    await review.load();
    await pumpEventQueue();
    expect(phone.listeners, 1);
    review.dispose();
    await pumpEventQueue();
    expect(phone.listeners, 0);
  });

  test('the look goes on after a search, until the next one', () async {
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 50));
    final phone = LookPhone(greetings(10))..looked.value = 0;
    final scan = ScanController(phone, MemoryNotes())..start();
    expect(phone.listeners, 0);
    while (scan.isRunning) {
      await settle();
    }
    await settle();
    expect(phone.listeners, 1);
    scan.start();
    expect(phone.listeners, 0);
    while (scan.isRunning) {
      await settle();
    }
    await settle();
    expect(phone.listeners, 1);
    await scan.erase();
    expect(phone.listeners, 0);
    scan.dispose();
  });

  testWidgets('the button says how many so far, and changes once', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final phone = LookPhone(greetings(12))..looked.value = 0;
    phone.withSomebody.add('look-0');
    await tester.pumpWidget(GalleryApp(engine: phone, store: FakeStore()));
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(Routes.review, arguments: Shelf.notSure)
        .ignore();
    await tester.pumpAndSettle();
    final title = text.shelfGoodMorning;
    Finder button(String label) => find.byWidgetPredicate(
      (w) => w is KitButton && w.spoken == '$label. $title',
    );
    final images = tester.getTopLeft(find.byType(ImageTile).first);
    expect(find.text(text.notSureTickNote), findsOneWidget);
    expect(button(text.screenshotsTickYear), findsNothing);
    expect(button(text.reviewUntickAll), findsNothing);
    expect(find.textContaining('so far'), findsNothing);

    phone.looked.value = 6;
    await tester.pumpAndSettle();
    await tester.tap(button(text.notSureTickSoFar('5')));
    await tester.pumpAndSettle();
    expect(find.text(text.reviewUntickAll), findsOneWidget);

    // More had the look, but the button stands still.
    phone.looked.value = 9;
    await tester.pumpAndSettle();
    expect(find.text(text.reviewUntickAll), findsOneWidget);
    expect(find.textContaining('so far'), findsNothing);

    phone.looked.value = null;
    await tester.pumpAndSettle();
    await tester.tap(button(text.screenshotsTickYear));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<ImageTile>(find.byType(ImageTile))
          .where((tile) => tile.ticked),
      hasLength(11),
    );
    expect(tester.getTopLeft(find.byType(ImageTile).first), images);
  });
}

/// An engine without the careful look.
class _NoLook implements EngineApi {
  _NoLook(this.images);

  final List<Finding> images;

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => images.skip(offset).take(limit).toList();

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
