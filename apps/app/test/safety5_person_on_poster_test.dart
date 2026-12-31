import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// B81: "Tick all" never takes an image with a person, also not on Posters. The
/// page says why that one is left out, and a tap of its own still ticks it.
void main() {
  test('one tap on a year leaves out the poster with a person', () async {
    final phone = _Phone();
    await phone.scan().drain<void>();
    final id = (await phone.posters(limit: 1)).single.item.id;
    final review = ReviewController.posters(phone, phone);
    addTearDown(review.dispose);
    await review.load();
    final year = review.groups.first;
    expect(year.items.first.item.id, id);
    review.tickWhole(year);
    expect(review.tickedCount, year.items.length - 1);
    expect(review.isTicked(id), isFalse);
    review.toggle(id);
    expect(review.isTicked(id), isTrue);
    // The check before each move does not take the person's own tick away.
    await review.checkTicks();
    expect(review.isTicked(id), isTrue);
  });

  testWidgets('it says that a person may be on it, and calls it no photo', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 6000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: _Phone(),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MoreRow, text.postersTitle));
    await tester.pumpAndSettle();
    final tiles = tester.widgetList<ImageTile>(find.byType(ImageTile)).toList();
    expect(tiles.first.semanticLabel, contains(text.reviewPerhapsPerson));
    expect(tiles.first.badge, isNotNull);
    expect(tiles[1].semanticLabel, isNot(contains(text.reviewPerhapsPerson)));
    await tester.longPress(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(text.reviewPerhapsPerson), findsOneWidget);
    expect(find.text(text.guard(Guard.faceInPhoto)), findsNothing);
  });
}

/// Somebody is on the oldest poster.
class _Phone extends PretendGallery {
  _Phone()
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  @override
  Future<List<Finding>> posters({int offset = 0, int limit = 120}) async {
    final found = await super.posters(offset: offset, limit: limit);
    return <Finding>[
      for (final (i, f) in found.indexed)
        offset + i == 0 ? f.withGuard(Guard.faceInPhoto) : f,
    ];
  }
}
