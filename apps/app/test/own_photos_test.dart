import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/own_pile.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

/// B78: photos that look alike, and blurred ones.
late AppText text;

Future<void> start(WidgetTester tester, EngineApi phone) async {
  tester.view
    ..physicalSize = const Size(360, 6000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(const Locale('en'));
  await tester.pumpWidget(
    GalleryApp(
      key: UniqueKey(),
      engine: phone,
      store: FakeStore(),
      locale: const Locale('en'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
  await tester.pumpAndSettle();
}

PretendGallery usual() => PretendGallery(
  count: 300,
  startAccess: PhotoAccess.full,
  tick: Duration.zero,
);

Finder row(String title) => find.widgetWithText(MoreRow, title);

Future<void> open(WidgetTester tester, String title) async {
  await tester.ensureVisible(row(title));
  await tester.pumpAndSettle();
  await tester.tap(row(title));
  await tester.pumpAndSettle();
}

int ticked(WidgetTester tester) => tester
    .widgetList<ImageTile>(find.byType(ImageTile, skipOffstage: false))
    .where((t) => t.ticked)
    .length;

void main() {
  testWidgets('two headings: what came in chats, and the person\'s own', (
    tester,
  ) async {
    final phone = usual();
    await start(tester, phone);
    double top(Finder what) => tester.getTopLeft(what).dy;
    final chats = top(find.text(text.fromChats));
    final own = top(find.text(text.ownTitle));
    expect(top(find.text(text.shelfGoodMorning).last), greaterThan(chats));
    expect(top(find.text(text.shelfGoodMorning).last), lessThan(own));
    // Photos from the camera are kept safe, and those are the person's own.
    expect(top(find.text(text.shelfProtected)), greaterThan(own));
    for (final title in <String>[
      text.videosTitle,
      text.screenshotsTitle,
      text.alikeTitle,
      text.blurredTitle,
    ]) {
      expect(top(row(title)), greaterThan(own), reason: title);
    }
    final alike = await phone.alikeSummary();
    expect(
      find.descendant(
        of: row(text.alikeTitle),
        matching: find.text(text.size(alike.bytes)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('without any, the two lines go once every photo was seen', (
    tester,
  ) async {
    final phone = _Slow();
    await start(tester, phone);
    phone.look.add(const OwnPhotosLook(done: 3, total: 90));
    await tester.pumpAndSettle();
    expect(find.text(text.ownLooking), findsNWidgets(2));
    await open(tester, text.alikeTitle);
    expect(find.text(text.ownLookingFar('3', '90')), findsOneWidget);
    // One comes while the page is open and empty.
    phone.isFound = true;
    phone.look.add(const OwnPhotosLook(done: 60, total: 90));
    await tester.pumpAndSettle();
    expect(find.byType(ImageTile), findsWidgets);
    phone.isFound = false;
    await tester.pageBack();
    await phone.look.close();
    await tester.pumpAndSettle();
    expect(find.text(text.ownLooking), findsNothing);
    expect(row(text.alikeTitle), findsNothing);
    expect(row(text.blurredTitle), findsNothing);
    expect(row(text.videosTitle), findsOneWidget);
  });

  testWidgets('nothing is ticked, and one tap ticks all but the first', (
    tester,
  ) async {
    final phone = usual();
    await start(tester, phone);
    await open(tester, text.alikeTitle);
    expect(find.text(text.alikeNote), findsOneWidget);
    expect(ticked(tester), 0);
    final first = (await phone.alikePhotos()).first;
    expect(first.shots.length, greaterThan(1));
    final button = find.widgetWithText(KitButton, text.alikeTickOthers).first;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(ticked(tester), first.shots.length - 1);
    final tiles = tester.widgetList<ImageTile>(find.byType(ImageTile));
    expect(tiles.first.ticked, isFalse);
    expect(tiles.first.semanticLabel, contains(text.alikeKeep));

    await pressMove(tester, text);
    await pressMove(tester, text);
    expect((await phone.binState()).count, first.shots.length - 1);
    // What is left of it is no group any more.
    final left = await phone.alikePhotos();
    expect(left.map((g) => g.key), isNot(contains(first.key)));
  });

  testWidgets('large, it says why it is here', (tester) async {
    await start(tester, usual());
    await open(tester, text.alikeTitle);
    await tester.longPress(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(text.whyAlike), findsOneWidget);
    expect(find.text(text.whyNotSure), findsNothing);
  });

  testWidgets('a year of blurred ones leaves out those with a person', (
    tester,
  ) async {
    final phone = usual();
    await start(tester, phone);
    await open(tester, text.blurredTitle);
    expect(find.text(text.blurredNote), findsOneWidget);
    expect(ticked(tester), 0);
    final buttons = find.widgetWithText(KitButton, text.screenshotsTickYear);
    while (buttons.evaluate().isNotEmpty) {
      await tester.tap(buttons.first);
      await tester.pumpAndSettle();
    }
    final all = await phone.blurredPhotos(limit: 1000);
    final others = all.where((shot) => shot.goesWithOthers).length;
    expect(others, lessThan(all.length));
    expect(find.text(text.reviewPicked(others, '$others')), findsOneWidget);
  });

  group('one tap', () {
    ReviewController review(List<AlikeGroup> groups) {
      final phone = _Fixed(groups);
      final review = ReviewController.own(phone, OwnPile.alike(phone));
      addTearDown(review.dispose);
      return review;
    }

    test('never ticks a favourite or an edited photo', () async {
      final it = review(<AlikeGroup>[
        AlikeGroup(
          key: 'm',
          shots: <OwnShot>[_shot('a'), _shot('b', others: false), _shot('c')],
        ),
      ]);
      await it.load();
      expect(it.tickedIds, isEmpty);
      it.tickWhole(it.groups.single);
      expect(it.tickedIds, <String>['c']);
      // By itself it can be ticked.
      it.toggle('b');
      expect(it.isTicked('b'), isTrue);
    });

    test('is taken back for one that has become the sharpest', () async {
      final groups = <AlikeGroup>[
        AlikeGroup(
          key: 'm',
          shots: <OwnShot>[_shot('a'), _shot('b'), _shot('c')],
        ),
      ];
      final it = review(groups);
      await it.load();
      it.tickWhole(it.groups.single);
      groups[0] = AlikeGroup(
        key: 'm',
        shots: <OwnShot>[_shot('b'), _shot('c')],
      );
      await it.checkTicks();
      expect(it.tickedIds, <String>['c']);
    });

    test('goes on with the next one after the sharpest has moved', () async {
      final it = review(<AlikeGroup>[
        AlikeGroup(
          key: 'm',
          shots: <OwnShot>[_shot('a'), _shot('b'), _shot('c')],
        ),
        AlikeGroup(key: 'n', shots: <OwnShot>[_shot('d'), _shot('e')]),
      ]);
      await it.load();
      it
        ..toggle('a')
        ..toggle('d')
        ..afterMove(moved: <String>['a', 'd'], failed: const <String>[]);
      // Of the second moment only one is left, and nothing to choose.
      expect(it.groups.single.items.map((f) => f.item.id), <String>['b', 'c']);
      it.tickWhole(it.groups.single);
      expect(it.tickedIds, <String>['c']);
    });

    test('never takes the rest when the sharpest is ticked already', () async {
      final it = review(<AlikeGroup>[
        AlikeGroup(
          key: 'm',
          shots: <OwnShot>[_shot('a'), _shot('b'), _shot('c')],
        ),
      ]);
      await it.load();
      final moment = it.groups.single;
      it
        ..toggle('a')
        ..tickWhole(moment);
      expect(it.tickedIds, <String>['a']);
      expect(it.canTickWhole(moment), isFalse);
      it
        ..toggle('a')
        ..tickWhole(moment);
      expect(it.tickedIds, <String>['b', 'c']);
    });

    test('leaves out one that the person has just kept', () async {
      final it = review(<AlikeGroup>[
        AlikeGroup(
          key: 'm',
          shots: <OwnShot>[_shot('a'), _shot('b'), _shot('c')],
        ),
      ]);
      await it.load();
      await it.keep(<String>['b']);
      it.tickWhole(it.groups.single);
      expect(it.tickedIds, <String>['c']);
    });
  });
}

OwnShot _shot(String id, {bool others = true}) => OwnShot(
  finding: Finding(
    item: MediaItem(
      id: id,
      source: MediaSource.camera,
      bytes: 1000,
      width: 4000,
      height: 3000,
      addedAt: DateTime(2026, 6),
    ),
    shelf: Shelf.notSure,
    // More than any engine should say.
    confidence: 100,
    guards: const <Guard>[Guard.takenWithCamera],
  ),
  goesWithOthers: others,
);

class _Fixed extends FakeEngine {
  _Fixed(this.groups);

  final List<AlikeGroup> groups;

  @override
  Future<List<AlikeGroup>> alikePhotos({
    int offset = 0,
    int limit = 60,
  }) async => groups.skip(offset).take(limit).toList();

  @override
  Future<void> keep(List<String> ids) async {}
}

/// The look at own photos goes as far as the test says.
class _Slow extends PretendGallery {
  _Slow()
    : super(startAccess: PhotoAccess.full, tick: Duration.zero, count: 50);

  final StreamController<OwnPhotosLook> look =
      StreamController<OwnPhotosLook>.broadcast();
  bool isFound = false;

  @override
  Stream<OwnPhotosLook> lookAtOwnPhotos() => look.stream;

  @override
  Future<AlikeSummary> alikeSummary() async => isFound
      ? const AlikeSummary(groups: 1, count: 1, bytes: 1000)
      : const AlikeSummary(groups: 0, count: 0, bytes: 0);

  @override
  Future<BlurredSummary> blurredSummary() async =>
      const BlurredSummary(count: 0, bytes: 0);

  @override
  Future<List<AlikeGroup>> alikePhotos({
    int offset = 0,
    int limit = 60,
  }) async => isFound && offset == 0
      ? <AlikeGroup>[
          AlikeGroup(key: 'm', shots: <OwnShot>[_shot('a'), _shot('b')]),
        ]
      : const <AlikeGroup>[];
}
