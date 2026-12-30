// Everything free, 11 at a time (B77, docs/input/price_model.md).

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/screens/pro_screen.dart';
import 'package:app/src/state/one_move.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/look_phone.dart';
import 'support/move.dart';

/// Notes every question to the phone, and can refuse images.
class _Phone extends PretendGallery {
  _Phone()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  final List<List<String>> asked = <List<String>>[];
  Set<String> refuses = const <String>{};

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    asked.add(ids);
    final result = await super.moveToBin(<String>[
      for (final id in ids)
        if (!refuses.contains(id)) id,
    ]);
    return BinResult(
      changedIds: result.changedIds,
      failedIds: <String>[...ids.where(refuses.contains)],
      bytes: result.bytes,
      cancelledByPerson: result.cancelledByPerson,
    );
  }

  Future<List<String>> ticked(Shelf shelf) async => <String>[
    for (final f in await findings(shelf, limit: 10000))
      if (f.tickedInAdvance) f.item.id,
  ];
}

late AppText text;
late MemoryNotes notes;

Future<void> start(
  WidgetTester tester,
  EngineApi phone, {
  StoreApi? store,
  bool cleanedBefore = true,
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(const Locale('en'));
  notes = MemoryNotes();
  if (cleanedBefore) {
    await notes.write('first_clean_done', 'yes');
    await notes.write('pro_card_shown', 'yes');
  }
  await tester.pumpWidget(
    GalleryApp(
      engine: phone,
      store: store ?? FakeStore(),
      notes: notes,
      locale: const Locale('en'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
  await tester.pumpAndSettle();
}

Future<void> go(WidgetTester tester, String route, [Object? to]) async {
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamed(route, arguments: to)
      .ignore();
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder button(String label) => find.widgetWithText(KitButton, label);

void main() {
  test('the two numbers', () {
    expect(OneMove.limit(ProStatus.free, isFirst: true), 51);
    expect(OneMove.limit(ProStatus.free, isFirst: false), 11);
    expect(OneMove.limit(ProStatus.unknown, isFirst: false), 11);
    expect(OneMove.limit(ProStatus.pro, isFirst: false), null);
  });

  testWidgets('the button and the price stand there before anybody chooses, '
      'and each next round is one tap', (tester) async {
    final phone = _Phone();
    await start(tester, phone);
    await go(tester, Routes.review, Shelf.goodMorning);
    final all = await phone.ticked(Shelf.goodMorning);
    final total = all.length;
    expect(total, greaterThan(33));
    expect(moveSome(text, 11, total), findsOneWidget);
    expect(
      button(text.moveAllFor(text.number(total), '₹199.00')),
      findsOneWidget,
    );

    await tap(tester, moveSome(text, 11, total));
    expect(find.text(text.confirmTitle(11, '11')), findsOneWidget);
    expect(find.textContaining(text.confirmRest), findsOneWidget);
    await tap(tester, moveButton(text).last);
    // No screen in between: the next eleven are ready.
    expect(moveSome(text, 11, total - 11), findsOneWidget);
    await tap(tester, moveSome(text, 11, total - 11));
    expect(find.text(text.confirmTitle(11, '11')), findsNothing);
    expect(moveSome(text, 11, total - 22), findsOneWidget);
    expect(phone.asked.map((ids) => ids.length), <int>[11, 11]);
    expect(phone.asked.expand((ids) => ids), all.take(22));

    // Until the last, which ends on Done with all of them.
    while (find.text(text.doneTitle).evaluate().isEmpty) {
      await tap(tester, moveButton(text));
    }
    expect(phone.asked.expand((ids) => ids), all);
    expect((await phone.binState()).count, total);
    expect(phone.asked.length, (total / 11).ceil());
  });

  testWidgets('a double tap moves eleven, not twice eleven', (tester) async {
    final phone = _Phone();
    await start(tester, phone);
    await go(tester, Routes.review, Shelf.goodMorning);
    final total = (await phone.ticked(Shelf.goodMorning)).length;
    await tap(tester, moveSome(text, 11, total));
    await tap(tester, moveButton(text).last);
    final spot = tester.getCenter(moveButton(text));
    await tester.tapAt(spot);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(spot);
    await tester.pumpAndSettle();
    expect(phone.asked.map((ids) => ids.length), <int>[11, 11]);
    expect(moveSome(text, 11, total - 22), findsOneWidget);
  });

  testWidgets('the very first clean takes 51, says how it goes on, and leads '
      'back to the rest', (tester) async {
    final phone = _Phone();
    await start(tester, phone, cleanedBefore: false);
    await go(tester, Routes.review, Shelf.goodMorning);
    final total = (await phone.ticked(Shelf.goodMorning)).length;
    expect(total, greaterThan(51 + 11));
    await tap(tester, moveSome(text, 51, total));
    await tap(tester, moveButton(text).last);
    expect(find.text(text.doneTitle), findsOneWidget);
    expect(find.text(text.doneProTitle('11')), findsOneWidget);
    expect(button(text.backToShelves), findsNothing);
    await tester.ensureVisible(button(text.doneMore));
    await tester.pumpAndSettle();
    await tap(tester, button(text.doneMore));
    expect(moveSome(text, 11, total - 51), findsOneWidget);
    await tap(tester, moveSome(text, 11, total - 51));
    expect(phone.asked.map((ids) => ids.length), <int>[51, 11]);

    // Done comes twice, and the question for a rating counts one clean.
    while (find.text(text.doneTitle).evaluate().isEmpty) {
      await tap(tester, moveButton(text));
    }
    expect(await notes.read('cleans'), '1');
  });

  testWidgets('a first clean of screenshots counts as well', (tester) async {
    final phone = _Phone();
    await start(tester, phone, cleanedBefore: false);
    await go(tester, Routes.screenshots);
    while (find.byType(ImageTile).evaluate().isEmpty) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    await tap(tester, find.byType(ImageTile).first);
    await pressMove(tester, text);
    await pressMove(tester, text);
    expect(find.text(text.doneTitle), findsOneWidget);
    await go(tester, Routes.review, Shelf.goodMorning);
    final total = (await phone.ticked(Shelf.goodMorning)).length;
    expect(moveSome(text, 11, total), findsOneWidget);
  });

  testWidgets('with Pro everything goes at once, and nothing speaks of money', (
    tester,
  ) async {
    final phone = _Phone();
    await start(tester, phone, store: FakeStore(start: ProStatus.pro));
    await go(tester, Routes.review, Shelf.goodMorning);
    final total = (await phone.ticked(Shelf.goodMorning)).length;
    expect(find.textContaining('₹'), findsNothing);
    await pressMove(tester, text);
    expect(
      find.text(text.confirmTitle(total, text.number(total))),
      findsOneWidget,
    );
    await pressMove(tester, text);
    expect(phone.asked.single.length, total);
  });

  testWidgets('the line leads to Pro, and whoever buys it there moves the rest '
      'at once, after one more question', (tester) async {
    final phone = _Phone();
    await start(tester, phone);
    await go(tester, Routes.review, Shelf.goodMorning);
    final total = (await phone.ticked(Shelf.goodMorning)).length;
    await pressMove(tester, text);
    await pressMove(tester, text);
    await tap(
      tester,
      button(text.moveAllFor(text.number(total - 11), '₹199.00')),
    );
    expect(find.byType(ProScreen), findsOneWidget);
    await tester.ensureVisible(button(text.proBuy('₹199.00')));
    await tester.pumpAndSettle();
    await tap(tester, button(text.proBuy('₹199.00')));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(moveButton(text), findsOneWidget);
    expect(button(text.reviewMove), findsOneWidget);
    await pressMove(tester, text);
    expect(
      find.text(text.confirmTitle(total - 11, text.number(total - 11))),
      findsOneWidget,
    );
    await pressMove(tester, text);
    expect((await phone.binState()).count, total);
    expect(find.text(text.doneTitle), findsOneWidget);
  });

  testWidgets('no in the phone\'s own box, and images it refuses, lose no '
      'choice and hold nothing up', (tester) async {
    final phone = _Phone();
    await start(tester, phone);
    await go(tester, Routes.review, Shelf.goodMorning);
    final all = await phone.ticked(Shelf.goodMorning);
    phone.personSaysNo = true;
    await pressMove(tester, text);
    await pressMove(tester, text);
    expect(moveSome(text, 11, all.length), findsOneWidget);
    phone
      ..personSaysNo = false
      ..refuses = all.take(3).toSet();
    // Nothing has moved yet, so our own question comes again.
    await pressMove(tester, text);
    expect(find.text(text.confirmTitle(11, '11')), findsOneWidget);
    await pressMove(tester, text);
    // The three stay without a tick, or they would be first in line again.
    expect(moveSome(text, 11, all.length - 11), findsOneWidget);
    expect(find.text(text.someFailed(3, '3')), findsOneWidget);
    expect((await phone.binState()).count, 8);
    await pressMove(tester, text);
    expect(phone.asked.last, all.skip(11).take(11));
  });

  testWidgets('a bar of the same height, whatever is ticked', (tester) async {
    await start(tester, _Phone());
    await go(tester, Routes.review, Shelf.festivals);
    final before = tester.getTopLeft(moveButton(text)).dy;
    // A festival of some images.
    await tap(tester, button(text.reviewUntickAll).first);
    expect(tester.getTopLeft(moveButton(text)).dy, before);
  });

  testWidgets('what was swiped away goes in one move', (tester) async {
    final phone = LookPhone.mixed(40);
    await start(tester, phone);
    await go(tester, Routes.review, Shelf.notSure);
    await tester.ensureVisible(button(text.swipeStart));
    await tester.pumpAndSettle();
    await tap(tester, button(text.swipeStart));
    var swiped = 0;
    while (button(text.swipeBin).evaluate().isNotEmpty) {
      await tap(tester, button(text.swipeBin));
      swiped++;
    }
    expect(swiped, greaterThan(OneMove.free));
    await pressMove(tester, text);
    expect(
      find.text(text.confirmTitle(swiped, text.number(swiped))),
      findsOneWidget,
    );
  });

  group('all shelves together', () {
    testWidgets('one button with Pro, after a page to look through', (
      tester,
    ) async {
      final phone = _Phone();
      await start(tester, phone, store: FakeStore(start: ProStatus.pro));
      final shelves = await phone.shelves();
      final total = shelves.fold(0, (n, s) => n + s.tickedCount);
      await tap(tester, button(text.allMove(text.number(total))));
      expect(find.text(text.allNote), findsOneWidget);
      expect(phone.asked, isEmpty);
      await pressMove(tester, text);
      await pressMove(tester, text);
      expect(phone.asked.single.length, total);
      for (final s in await phone.shelves()) {
        expect(s.tickedCount, 0);
      }
    });

    testWidgets('without Pro the same page moves the first 11 and says so', (
      tester,
    ) async {
      final phone = _Phone();
      await start(tester, phone);
      final shelves = await phone.shelves();
      final total = shelves.fold(0, (n, s) => n + s.tickedCount);
      expect(button(text.allMove(text.number(total))), findsNothing);
      await tap(tester, button(text.allSee(text.number(total))));
      expect(moveSome(text, 11, total), findsOneWidget);
      // Nothing that is guarded, devotional or unsure stands here.
      for (final tile in tester.widgetList<ImageTile>(
        find.byType(ImageTile, skipOffstage: false),
      )) {
        expect(tile.ticked, isTrue);
      }
    });
  });
}
