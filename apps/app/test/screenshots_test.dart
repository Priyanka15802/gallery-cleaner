import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/pro_screen.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

late AppText text;

/// Starts the app on [phone] and waits on the shelves until the search is
/// over.
Future<void> start(
  WidgetTester tester,
  EngineApi phone, {
  StoreApi? store,
}) async {
  // Tall, so that many images are on the screen at once.
  tester.view
    ..physicalSize = const Size(360, 6000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(const Locale('en'));
  await tester.pumpWidget(
    GalleryApp(
      key: UniqueKey(),
      engine: phone,
      store: store ?? FakeStore(),
      locale: const Locale('en'),
    ),
  );
  await tester.pumpAndSettle();
  await press(tester, text.welcomeButton);
}

PretendGallery usual() => PretendGallery(
  count: 300,
  startAccess: PhotoAccess.full,
  tick: Duration.zero,
);

Finder button(String label) => find.widgetWithText(KitButton, label);

Finder get row => find.widgetWithText(ShelfTile, text.screenshotsTitle);

Future<void> press(WidgetTester tester, String label) async {
  await tester.ensureVisible(button(label).last);
  await tester.pumpAndSettle();
  await tester.tap(button(label).last);
  await tester.pumpAndSettle();
}

Future<void> open(WidgetTester tester) async {
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

int ticked(WidgetTester tester) => tester
    .widgetList<ImageTile>(find.byType(ImageTile, skipOffstage: false))
    .where((t) => t.ticked)
    .length;

Finder yearButton(int year, String label) => find.byWidgetPredicate(
  (w) => w is KitButton && w.spoken == '$label. $year',
);

void main() {
  testWidgets('the row says how many, how large and from when', (tester) async {
    final phone = usual();
    await start(tester, phone);
    final summary = await phone.screenshotSummary();
    final oldest = (await phone.screenshots(limit: 1)).single.item.addedAt;
    Finder inRow(String words) =>
        find.descendant(of: row, matching: find.text(words));
    expect(
      inRow(
        text.screenshotsFound(
          summary.count,
          text.number(summary.count),
          text.size(summary.bytes),
        ),
      ),
      findsOneWidget,
    );
    expect(inRow(text.screenshotsOldest(text.month(oldest))), findsOneWidget);
    expect(inRow(text.proBadge), findsOneWidget);
    // Under the shelves and Videos.
    final videos = find.widgetWithText(ShelfTile, text.videosTitle);
    expect(
      tester.getTopLeft(row).dy,
      greaterThan(tester.getBottomLeft(videos).dy),
    );
  });

  testWidgets('no row without screenshots', (tester) async {
    await start(tester, _NoScreenshots());
    expect(find.widgetWithText(ShelfTile, text.videosTitle), findsOneWidget);
    expect(row, findsNothing);
  });

  testWidgets('by year, the oldest first, and nothing is ticked', (
    tester,
  ) async {
    final phone = usual();
    await start(tester, phone);
    await open(tester);
    expect(find.text(text.screenshotsNote), findsOneWidget);
    expect(find.text(text.reviewProNote), findsOneWidget);
    expect(ticked(tester), 0);
    final all = await phone.screenshots(limit: 1000);
    final first = all.first.item.addedAt.year;
    final last = all.last.item.addedAt.year;
    expect(first, lessThan(last));
    expect(
      tester.getTopLeft(find.text('$first')).dy,
      lessThan(tester.getTopLeft(find.text('$last')).dy),
    );
    expect(tester.widget<KitButton>(button(text.reviewMove)).onPressed, isNull);
  });

  testWidgets('one tap ticks a year and only that year, one unticks it', (
    tester,
  ) async {
    final phone = usual();
    await start(tester, phone);
    await open(tester);
    final all = await phone.screenshots(limit: 1000);
    final year = all.first.item.addedAt.year;
    final ofYear = all.where((f) => f.item.addedAt.year == year).length;
    String picked(int n) => text.reviewPicked(n, text.number(n));

    // One is ticked by hand, and the year can still be ticked as a whole.
    await tester.tap(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(picked(1)), findsOneWidget);
    await tester.tap(yearButton(year, text.screenshotsTickYear));
    await tester.pumpAndSettle();
    expect(find.text(picked(ofYear)), findsOneWidget);
    expect(ofYear, lessThan(all.length));

    await tester.tap(yearButton(year, text.reviewUntickAll));
    await tester.pumpAndSettle();
    expect(find.text(picked(0)), findsWidgets);
    expect(ticked(tester), 0);
  });

  testWidgets('large, it says why it is here and is still not ticked', (
    tester,
  ) async {
    await start(tester, usual());
    await open(tester);
    await tester.longPress(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(text.whyScreenshot), findsOneWidget);
    expect(find.text(text.whyNotSure), findsNothing);
    expect(button(text.reviewTickOne), findsOneWidget);
  });

  testWidgets('without Pro, Move opens the Pro screen and moves nothing', (
    tester,
  ) async {
    final phone = usual();
    await start(tester, phone);
    await open(tester);
    await tester.tap(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await press(tester, text.reviewMove);
    expect(find.byType(ProScreen), findsOneWidget);
    expect(find.text(text.proScreenshots), findsOneWidget);
    expect((await phone.binState()).count, 0);
  });

  testWidgets('with Pro they move, and the row counts what is left', (
    tester,
  ) async {
    final phone = usual();
    await start(tester, phone, store: FakeStore(start: ProStatus.pro));
    final before = (await phone.screenshotSummary()).count;
    await open(tester);
    await tester.tap(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await press(tester, text.reviewMove);
    expect(find.text(text.confirmTitle(1, text.number(1))), findsOneWidget);
    await press(tester, text.reviewMove);
    expect((await phone.binState()).count, 1);
    await press(tester, text.backToShelves);
    final left = await phone.screenshotSummary();
    expect(left.count, before - 1);
    expect(
      find.text(
        text.screenshotsFound(
          left.count,
          text.number(left.count),
          text.size(left.bytes),
        ),
      ),
      findsOneWidget,
    );
  });

  test('nothing is ticked in advance, whatever the engine says', () async {
    final review = _review(<Finding>[
      _finding('a', 2023, shelf: Shelf.goodMorning, confidence: 100),
      _finding('b', 2024),
    ]);
    await review.load();
    expect(review.tickedCount, 0);
    expect(
      <int?>[for (final group in review.groups) group.year],
      <int>[2023, 2024],
    );
  });

  test('a year leaves out what is kept safe', () async {
    final review = _review(<Finding>[
      _finding('plain', 2023),
      _finding('kept', 2023, guards: const <Guard>[Guard.keptByUser]),
      _finding(
        'ticket',
        2023,
        shelf: Shelf.protected,
        guards: const <Guard>[Guard.ticket],
      ),
    ]);
    await review.load();
    final year = review.groups.single;
    expect(review.canTickYear(year), isTrue);
    review.tickYear(year);
    expect(review.tickedIds, <String>['plain']);
    expect(review.canTickYear(year), isFalse);
    review.toggle('ticket');
    expect(review.isTicked('ticket'), isFalse);
  });
}

ReviewController _review(List<Finding> found) {
  final api = _Given(found);
  return ReviewController.screenshots(api, api);
}

Finding _finding(
  String id,
  int year, {
  Shelf shelf = Shelf.notSure,
  int confidence = 40,
  List<Guard> guards = const <Guard>[],
}) => Finding(
  item: MediaItem(
    id: id,
    source: MediaSource.screenshot,
    bytes: 1000,
    width: 1080,
    height: 2400,
    addedAt: DateTime(year, 5),
  ),
  shelf: shelf,
  confidence: confidence,
  guards: guards,
);

/// An engine whose screenshots the test chooses.
class _Given extends FakeEngine {
  _Given(this._found) : super(startAccess: PhotoAccess.full);

  final List<Finding> _found;

  @override
  Future<List<Finding>> screenshots({int offset = 0, int limit = 120}) async =>
      _found.skip(offset).take(limit).toList();
}

/// The usual pretend phone, without any screenshots.
class _NoScreenshots extends PretendGallery {
  _NoScreenshots()
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  @override
  Future<ScreenshotSummary> screenshotSummary() async =>
      const ScreenshotSummary(count: 0, bytes: 0);

  @override
  Future<List<Finding>> screenshots({int offset = 0, int limit = 120}) async =>
      const <Finding>[];
}
