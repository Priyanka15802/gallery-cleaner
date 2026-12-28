import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/visit.dart';

/// What somebody sees who comes back: what is new, and that the app looked
/// again (B59, fourteen days with the app).
class _Phone extends FakeEngine {
  _Phone(this.clock)
    : super(startAccess: PhotoAccess.full, count: 0, tick: Duration.zero);

  final DateTime Function() clock;
  final List<Finding> items = <Finding>[];
  int searches = 0;

  void arrive(int count, {Shelf shelf = Shelf.goodMorning}) {
    for (var i = 0; i < count; i++) {
      items.add(
        Finding(
          item: MediaItem(
            id: '${items.length}',
            source: MediaSource.whatsapp,
            bytes: 100000,
            width: 1080,
            height: 1080,
            addedAt: clock(),
          ),
          shelf: shelf,
          confidence: 90,
        ),
      );
    }
  }

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    searches++;
    yield ScanProgress(
      stage: ScanStage.done,
      done: items.length,
      total: items.length,
      foundCount: items.length,
      foundBytes: 0,
    );
  }

  @override
  Future<List<ShelfSummary>> shelves() async => <ShelfSummary>[
    for (final shelf in Shelf.values)
      if (items.any((f) => f.shelf == shelf))
        ShelfSummary(
          shelf: shelf,
          count: items.where((f) => f.shelf == shelf).length,
          bytes: 100000,
          tickedCount: shelf == Shelf.goodMorning ? 1 : 0,
          tickedBytes: 0,
          coverIds: const <String>[],
        ),
  ];

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async =>
      (items.where((f) => f.shelf == shelf).toList()
            ..sort((a, b) => b.item.addedAt.compareTo(a.item.addedAt)))
          .skip(offset)
          .take(limit)
          .toList();
}

void main() {
  setUpAll(loadFonts);
  late AppText text;
  late DateTime now;
  late _Phone phone;
  late MemoryNotes notes;

  setUp(() async {
    text = await AppText.delegate.load(const Locale('en'));
    now = DateTime(2027, 1, 8, 19);
    phone = _Phone(() => now)..arrive(200);
    notes = MemoryNotes();
  });

  /// The app is started afresh.
  Future<void> open(WidgetTester tester, {bool start = true}) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GalleryApp(
        key: UniqueKey(),
        engine: phone,
        store: FakeStore(),
        notes: notes,
        locale: const Locale('en'),
        now: () => now,
      ),
    );
    await tester.pumpAndSettle();
    if (!start) return;
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
  }

  Future<void> comeBack(WidgetTester tester) async {
    for (final state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('says what is new since the last visit', (tester) async {
    await open(tester);
    expect(find.textContaining(' new'), findsNothing);

    now = DateTime(2027, 1, 9, 9);
    phone
      ..arrive(130)
      ..arrive(3, shelf: Shelf.protected);
    now = DateTime(2027, 1, 9, 19);
    await open(tester);
    expect(find.text(text.shelfNews('130')), findsOneWidget);
    // Once at the top for all, once on the shelf. Not on Kept safe.
    expect(find.text(text.newSince(130)), findsOneWidget);
    expect(find.textContaining('new'), findsNWidgets(2));

    // Closed and opened again a moment later, it is the same visit.
    now = now.add(const Duration(minutes: 5));
    await open(tester);
    expect(find.text(text.shelfNews('130')), findsOneWidget);

    // Later, nothing else came.
    now = now.add(const Duration(hours: 2));
    await open(tester);
    expect(find.textContaining(' new'), findsNothing);
  });

  testWidgets('what is new, ticked and free leads the shelves', (tester) async {
    phone.arrive(300, shelf: Shelf.notSure);
    await open(tester);
    now = DateTime(2027, 1, 9, 9);
    phone
      ..arrive(20, shelf: Shelf.festivals)
      ..arrive(9, shelf: Shelf.notSure)
      ..arrive(4);
    now = DateTime(2027, 1, 9, 19);
    await open(tester);
    expect(
      <String>[
        for (final tile in tester.widgetList<ShelfTile>(find.byType(ShelfTile)))
          tile.title,
      ],
      <String>[
        for (final shelf in const <Shelf>[
          Shelf.goodMorning,
          Shelf.festivals,
          Shelf.notSure,
        ])
          text.shelf(shelf),
      ],
    );
  });

  test('the bin list drops exactly what the phone deleted by itself', () async {
    final log = BinLog(MemoryNotes());
    await log.answered(moved: <String>['a', 'b', 'c', 'd'], notMoved: []);
    Future<void> phoneHas(Set<String> ids) =>
        log.dropOldest(ids.length, (id) async => ids.contains(id));
    // Not the oldest: somebody else took it out, so nothing is sure.
    await phoneHas(<String>{'a', 'b', 'd'});
    expect(await log.ids(), hasLength(4));
    await phoneHas(<String>{'c', 'd'});
    expect(await log.ids(), <String>['c', 'd']);
  });

  testWidgets('says welcome back only to someone who was here', (tester) async {
    await open(tester, start: false);
    expect(find.text(text.welcomeLine), findsOneWidget);
    await open(tester);
    await open(tester, start: false);
    expect(find.text(text.welcomeBack), findsOneWidget);
    expect(find.text(text.welcomeLine), findsNothing);
  });

  testWidgets('starts anew when it was open since yesterday', (tester) async {
    await open(tester);
    expect(phone.searches, 1);
    now = now.add(const Duration(hours: 1));
    await comeBack(tester);
    expect(find.byType(ShelfTile), findsOneWidget);

    now = DateTime(2027, 1, 9, 9);
    phone.arrive(14);
    now = DateTime(2027, 1, 9, 19);
    await comeBack(tester);
    expect(find.text(text.welcomeBack), findsOneWidget);
    expect(phone.searches, 1);
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
    expect(phone.searches, 2);
    expect(find.text(text.shelfNews('14')), findsOneWidget);
  });

  testWidgets('does so only once the person is back on the shelves', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byType(ShelfTile).first);
    await tester.pumpAndSettle();
    now = DateTime(2027, 1, 9, 19);
    await comeBack(tester);
    expect(find.byType(ImageTile), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(text.welcomeBack), findsOneWidget);
  });
}
