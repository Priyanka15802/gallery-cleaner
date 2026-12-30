// C36, finding 1 in docs/input/review_engine_code.md. Copy to
// apps/app/test/c36_ticks_checked_before_move_test.dart and run with
// `flutter test test/c36_ticks_checked_before_move_test.dart` in apps/app.
//
// A shelf is read once, when it opens. While it is open the search goes on,
// and the engine can take a tick away: with the real engine this happens at
// the end of a search, when a smaller copy of a photo of people (ticked on
// Good morning for its greeting) is found to be a copy of the HD one, on which
// the careful look saw the people. The shelf still shows the image ticked, and
// Move sends it, because nothing asks the engine again before the question.
import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/app_scope.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

/// The pretend engine, with one image that the search later takes off its
/// ticked shelf and puts on Take a look.
class _Phone extends PretendGallery {
  _Phone()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  /// What the search has since learned: these show people.
  final Set<String> withdrawn = <String>{};

  /// What the app asked to move.
  final List<String> asked = <String>[];

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async {
    if (shelf == Shelf.notSure && offset == 0) {
      // Where the engine has put it now, unticked.
      final moved = <Finding>[
        for (final f in await super.findings(Shelf.goodMorning, limit: 10000))
          if (withdrawn.contains(f.item.id))
            Finding(
              item: f.item,
              shelf: Shelf.notSure,
              confidence: 40,
              reasons: f.reasons,
            ),
      ];
      return <Finding>[
        ...moved,
        ...await super.findings(shelf, offset: offset, limit: limit),
      ];
    }
    final found = await super.findings(
      shelf,
      offset: offset,
      limit: limit,
      festivalKey: festivalKey,
    );
    if (shelf != Shelf.goodMorning) return found;
    return <Finding>[
      for (final f in found)
        if (!withdrawn.contains(f.item.id)) f,
    ];
  }

  @override
  Future<BinResult> moveToBin(List<String> ids) {
    asked.addAll(ids);
    return super.moveToBin(ids);
  }
}

void main() {
  testWidgets('Move leaves out an image that the engine has stopped ticking '
      'since the shelf was opened', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    final phone = _Phone();
    await tester.pumpWidget(
      GalleryApp(
        engine: phone,
        store: FakeStore(start: ProStatus.pro),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
    await tester.pumpAndSettle();

    // The person opens Good morning. Everything on it is ticked for them.
    final tile = find.widgetWithText(ShelfTile, text.shelf(Shelf.goodMorning));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewScreen), findsOneWidget);
    final ticked = <String>[
      for (final f in await phone.findings(Shelf.goodMorning, limit: 10000))
        if (f.tickedInAdvance) f.item.id,
    ];
    expect(ticked.length, greaterThan(1));
    final photoOfPeople = ticked.first;

    // Meanwhile the search learns that this one shows two people, and ends.
    phone.withdrawn.add(photoOfPeople);
    final scope = AppScope.of(tester.element(find.byType(ReviewScreen)));
    scope.scan.start();
    await tester.pumpAndSettle();
    expect(
      (await phone.findings(
        Shelf.notSure,
        limit: 10000,
      )).singleWhere((f) => f.item.id == photoOfPeople).tickedInAdvance,
      isFalse,
      reason: 'the engine no longer ticks it',
    );

    // The person did not tap it. They press Move and confirm.
    final move = moveButton(text);
    await tester.tap(move.last);
    await tester.pumpAndSettle();
    await tester.tap(move.last);
    await tester.pumpAndSettle();

    expect(phone.asked, isNotEmpty, reason: 'the others were moved');
    expect(
      phone.asked,
      isNot(contains(photoOfPeople)),
      reason:
          'the engine took this tick away after the shelf was read, and the '
          'person never tapped it: it went to the bin all the same',
    );
  });
}
