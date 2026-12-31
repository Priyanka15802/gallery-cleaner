// The fifth look at safety (C52 part 2, B81): what goes to the bin is what the
// button said and what was ticked, round after round.

import 'dart:async';
import 'dart:math';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

class RoundsPhone extends PretendGallery {
  RoundsPhone()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  final List<List<String>> asked = <List<String>>[];

  /// Not in the gallery any more, or refused by the phone.
  final Set<String> refuses = <String>{};

  /// The engine has stopped ticking these.
  final Set<String> withdrawn = <String>{};

  /// Holds the phone's own question back, as a slow phone does.
  Completer<void>? slow;

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => <Finding>[
    for (final f in await super.findings(
      shelf,
      offset: offset,
      limit: limit,
      festivalKey: festivalKey,
    ))
      withdrawn.contains(f.item.id) ? f.withGuard(Guard.faceInPhoto) : f,
  ];

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    asked.add(List<String>.of(ids));
    await slow?.future;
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

Future<RoundsPhone> open(
  WidgetTester tester,
  String route, {
  Object? to,
  ProStatus status = ProStatus.free,
  bool cleanedBefore = true,
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(const Locale('en'));
  final phone = RoundsPhone();
  final notes = MemoryNotes();
  if (cleanedBefore) await notes.write('first_clean_done', 'yes');
  await notes.write('pro_card_shown', 'yes');
  await tester.pumpWidget(
    GalleryApp(
      engine: phone,
      store: FakeStore(start: status),
      notes: notes,
      locale: const Locale('en'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamed(route, arguments: to)
      .ignore();
  await tester.pumpAndSettle();
  return phone;
}

void main() {
  testWidgets('an image cannot lose or get its tick between the press and the '
      "phone's own question", (tester) async {
    final phone = await open(tester, Routes.review, to: Shelf.goodMorning);
    // The first round, so that the next one comes without our question.
    await pressMove(tester, text);
    await pressMove(tester, text);
    final tile = find.byType(ImageTile).first;
    expect(tester.widget<ImageTile>(tile).ticked, isTrue);

    phone.slow = Completer<void>();
    await tester.tap(moveButton(text));
    await tester.pump(const Duration(milliseconds: 50));
    // The phone is slow to ask, and the person taps the first image.
    await tester.tap(tile, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
    // Either it goes and shows its tick, or it stays.
    expect(tester.widget<ImageTile>(tile).ticked, isTrue);
    phone.slow!.complete();
    phone.slow = null;
    await tester.pumpAndSettle();

    // Afterwards everything can be tapped again.
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<ImageTile>(tile).ticked, isFalse);
  });

  testWidgets('eleven that the phone does not move do not hold up the others', (
    tester,
  ) async {
    final phone = await open(tester, Routes.review, to: Shelf.goodMorning);
    final all = await phone.ticked(Shelf.goodMorning);
    phone.refuses.addAll(all.take(11));
    await pressMove(tester, text);
    await pressMove(tester, text);
    expect(find.text(text.someFailed(11, '11')), findsOneWidget);
    expect(moveSome(text, 11, all.length - 11), findsOneWidget);
    // Nothing has moved, so our own question comes again.
    await pressMove(tester, text);
    await pressMove(tester, text);
    expect(phone.asked.last, all.skip(11).take(11));
  });

  testWidgets('when all have failed, all keep their ticks', (tester) async {
    final phone = await open(
      tester,
      Routes.review,
      to: Shelf.goodMorning,
      status: ProStatus.pro,
    );
    final all = await phone.ticked(Shelf.goodMorning);
    phone.refuses.addAll(all);
    await pressMove(tester, text);
    await pressMove(tester, text);
    final count = all.length;
    expect(
      find.text(text.reviewPicked(count, text.number(count))),
      findsOneWidget,
    );
  });

  testWidgets('a no in the first clean keeps its 51, and only a yes uses them '
      'up', (tester) async {
    final phone = await open(
      tester,
      Routes.review,
      to: Shelf.goodMorning,
      cleanedBefore: false,
    );
    final all = await phone.ticked(Shelf.goodMorning);
    phone.personSaysNo = true;
    await pressMove(tester, text);
    await pressMove(tester, text);
    expect((await phone.binState()).count, 0);
    expect(moveSome(text, 51, all.length), findsOneWidget);
    phone.personSaysNo = false;
    await pressMove(tester, text);
    await pressMove(tester, text);
    expect(phone.asked.last, all.take(51));
    expect((await phone.binState()).count, 51);
  });

  // On one shelf and on all together: at random the person taps images, says no,
  // and the search takes ticks back, while the phone refuses some.
  for (final (route, shelf) in <(String, Shelf?)>[
    (Routes.review, Shelf.goodMorning),
    (Routes.review, Shelf.copies),
    (Routes.everything, null),
  ]) {
    testWidgets('only what is ticked goes, and never more than the button '
        'says: ${shelf?.name ?? 'all together'}', (tester) async {
      final phone = await open(tester, route, to: shelf);
      final random = Random(5);
      final takenOff = <String>{};
      var taps = 0;
      // Where the words above leave little room for images.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -150));
      await tester.pumpAndSettle();
      final shelves = shelf == null ? Shelf.values : <Shelf>[shelf];
      final allowed = <String>{
        for (final one in shelves) ...await phone.ticked(one),
      };
      for (var step = 0; step < 60; step++) {
        if (find.text(text.doneTitle).evaluate().isNotEmpty) break;
        switch (random.nextInt(6)) {
          case 0 || 1:
            final tiles = find.byType(ImageTile).hitTestable();
            if (tiles.evaluate().isEmpty) continue;
            taps++;
            final at = random.nextInt(tiles.evaluate().length);
            final tile = tester.widget<ImageTile>(tiles.at(at));
            if (tile.onTap == null) continue;
            final id = _idOf(tester, tiles.at(at));
            await tester.tap(tiles.at(at));
            await tester.pumpAndSettle();
            tile.ticked ? takenOff.add(id) : takenOff.remove(id);
            if (!tile.ticked) allowed.add(id);
          case 2:
            final left = allowed.difference(
              phone.asked.expand((a) => a).toSet(),
            );
            if (left.isNotEmpty) {
              phone.withdrawn.add(left.elementAt(random.nextInt(left.length)));
            }
          case 3:
            phone.personSaysNo = !phone.personSaysNo;
          case 4:
            if (allowed.isNotEmpty) {
              phone.refuses.add(
                allowed.elementAt(random.nextInt(allowed.length)),
              );
            }
          case _:
            final said = _said(tester);
            final before = phone.asked.length;
            await pressMove(tester, text);
            if (phone.asked.length == before &&
                moveButton(text).evaluate().length > 1) {
              await pressMove(tester, text);
            }
            if (phone.asked.length == before) continue;
            final ids = phone.asked.last;
            expect(ids.length, lessThanOrEqualTo(said));
            expect(ids.length, lessThanOrEqualTo(11));
            expect(ids.toSet(), hasLength(ids.length));
            expect(ids.where(takenOff.contains), isEmpty);
            expect(ids.where((id) => !allowed.contains(id)), isEmpty);
        }
      }
      expect(phone.asked.length, greaterThan(3));
      expect(taps, greaterThan(5));
    });
  }
}

String _idOf(WidgetTester tester, Finder tile) =>
    (tester
                .widget(
                  find
                      .ancestor(
                        of: tile,
                        matching: find.byWidgetPredicate(
                          (w) => w.key is ValueKey<String>,
                        ),
                      )
                      .first,
                )
                .key!
            as ValueKey<String>)
        .value;

/// How many the button says it moves.
int _said(WidgetTester tester) {
  final label = tester.widget<KitButton>(moveButton(text)).label;
  final number = RegExp('[0-9]+').firstMatch(label)?[0];
  return number == null ? 11 : int.parse(number);
}
