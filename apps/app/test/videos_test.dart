import 'dart:typed_data';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/state/one_move.dart';
import 'package:app/src/app.dart';
import 'package:app/src/screens/pro_screen.dart';
import 'package:app/src/screens/videos_screen.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';
import 'support/video_phone.dart';

late AppText text;

/// Starts the app on a phone that already lets it see photos, and waits on
/// the shelves until the search is over.
Future<void> start(
  WidgetTester tester,
  EngineApi phone, {
  StoreApi? store,
  Locale locale = const Locale('en'),
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(locale);
  await tester.pumpWidget(
    GalleryApp(
      key: UniqueKey(),
      engine: phone,
      store: store ?? FakeStore(),
      locale: locale,
    ),
  );
  await tester.pumpAndSettle();
  await press(tester, text.welcomeButton);
}

Finder button(String label) => find.widgetWithText(KitButton, label);

Finder get videosTile => find.widgetWithText(MoreRow, text.videosTitle);

Future<void> press(WidgetTester tester, String label) async {
  await tester.ensureVisible(button(label).last);
  await tester.pumpAndSettle();
  await tester.tap(button(label).last);
  await tester.pumpAndSettle();
}

Future<void> openVideos(WidgetTester tester) async {
  await tester.ensureVisible(videosTile);
  await tester.pumpAndSettle();
  await tester.tap(videosTile);
  await tester.pumpAndSettle();
}

/// The grid may begin below the edge of a small screen.
Future<void> scrollToGrid(WidgetTester tester) async {
  while (find.byType(ImageTile).evaluate().isEmpty) {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
  }
}

/// The videos the grid has built, in its order, and whether each is ticked.
List<(String, bool)> shownVideos(WidgetTester tester) => <(String, bool)>[
  for (final element
      in find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('fake-video-'),
          )
          .evaluate())
    (
      (element.widget.key! as ValueKey<String>).value,
      tester
          .widget<ImageTile>(
            find.descendant(
              of: find.byWidget(element.widget, skipOffstage: false),
              matching: find.byType(ImageTile, skipOffstage: false),
              skipOffstage: false,
            ),
          )
          .ticked,
    ),
];

/// Every video on the phone, by its id.
Future<Map<String, Finding>> allVideos(VideoApi phone) async =>
    <String, Finding>{
      for (final f in await phone.videos(limit: 100000)) f.item.id: f,
    };

void main() {
  testWidgets('nothing asks about videos before Videos is opened', (
    tester,
  ) async {
    final phone = VideoPhone(startAccess: PhotoAccess.notAsked);
    await start(tester, phone);
    // The photo question, then the shelves.
    await press(tester, text.permissionButton);
    expect(videosTile, findsOneWidget);
    expect(phone.asked, 0);

    await openVideos(tester);
    expect(find.text(text.videosAskTitle), findsOneWidget);
    expect(find.text(text.videosWhy), findsOneWidget);
    // Opening says why first. Only Continue shows the phone's question.
    expect(phone.asked, 0);
    await press(tester, text.permissionButton);
    expect(phone.asked, 1);
    expect(find.text(text.videosHint), findsOneWidget);
  });

  testWidgets('a refusal can be asked again', (tester) async {
    final phone = VideoPhone(videoAnswer: PhotoAccess.denied);
    await start(tester, phone);
    await openVideos(tester);
    await press(tester, text.permissionButton);
    expect(find.text(text.videosDenied), findsOneWidget);
    expect(button(text.permissionAskAgain), findsOneWidget);
    expect(find.byType(ImageTile), findsNothing);
  });

  testWidgets('when the phone will not ask, it shows the way to settings', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.blocked);
    await start(tester, phone);
    await openVideos(tester);
    expect(find.text(text.videosBlocked), findsOneWidget);
    expect(button(text.permissionOpenSettings), findsOneWidget);
    expect(find.byType(ImageTile), findsNothing);
  });

  testWidgets('with only some videos shared, the person chooses', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.selectedOnly);
    await start(tester, phone);
    await openVideos(tester);
    expect(find.text(text.videosSelected), findsOneWidget);
    expect(button(text.videosAllowAll), findsOneWidget);
    await press(tester, text.videosUseSelected);
    await scrollToGrid(tester);
    expect(find.byType(ImageTile), findsWidgets);
  });

  testWidgets('largest first, and only an extra copy is ticked', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await start(tester, phone);
    await openVideos(tester);
    // Tall, so that many videos are on the screen at once.
    tester.view.physicalSize = const Size(360, 2400);
    await tester.pumpAndSettle();
    final all = await allVideos(phone);
    final shown = shownVideos(tester);
    expect(shown.length, greaterThan(6));

    final sizes = <int>[for (final (id, _) in shown) all[id]!.item.bytes];
    for (var i = 1; i < sizes.length; i++) {
      expect(sizes[i], lessThanOrEqualTo(sizes[i - 1]), reason: 'place $i');
    }

    for (final (id, ticked) in shown) {
      final f = all[id]!;
      final extraCopy =
          f.shelf == Shelf.copies && !f.isBestCopy && f.guards.isEmpty;
      expect(ticked, extraCopy, reason: id);
    }
    expect(shown.where((v) => v.$2), isNotEmpty);

    // Every ticked video in the whole list, not only the ones on screen.
    final picks = all.values.where((f) => f.tickedInAdvance).toList();
    expect(
      picks.every((f) => f.shelf == Shelf.copies && !f.isBestCopy),
      isTrue,
    );
    expect(
      find.text(text.videosPicked(picks.length, text.number(picks.length))),
      findsOneWidget,
    );
  });

  testWidgets('a video kept safe cannot be ticked, and says why', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await start(tester, phone);
    await openVideos(tester);
    final all = await allVideos(phone);
    final safe = all.values.firstWhere((f) => f.shelf == Shelf.protected);
    final tile = find.byKey(ValueKey<String>(safe.item.id));
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final picture = find.descendant(of: tile, matching: find.byType(ImageTile));
    expect(tester.widget<ImageTile>(picture).onTap, isNull);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    // A tap opens the large view with the reasons, and no tick.
    expect(find.text(text.whyHere), findsOneWidget);
    expect(find.text(text.guardTakenWithCamera), findsOneWidget);
    expect(button(text.videosTickOne), findsNothing);
  });

  testWidgets('a copy says it is the same video, in words', (tester) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await start(tester, phone);
    await openVideos(tester);
    final all = await allVideos(phone);
    await scrollToGrid(tester);
    while (!shownVideos(tester).any((v) => v.$2)) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -100));
      await tester.pumpAndSettle();
    }
    final ticked = shownVideos(tester).firstWhere((v) => v.$2).$1;
    await tester.ensureVisible(find.byKey(ValueKey<String>(ticked)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(ValueKey<String>(ticked)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(text.reasonSameVideoAgain),
      50,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(text.reasonSameImageAgain), findsNothing);
    expect(button(text.videosUntickOne), findsOneWidget);
    expect(
      find.textContaining(text.size(all[ticked]!.item.bytes)),
      findsOneWidget,
    );
  });

  testWidgets('without Pro they move too', (tester) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await start(tester, phone);
    await openVideos(tester);
    final count = (await allVideos(phone)).values
        .where((f) => f.tickedInAdvance)
        .length;
    expect(count, lessThanOrEqualTo(OneMove.first));
    await pressMove(tester, text);
    await pressMove(tester, text);
    expect(find.byType(ProScreen), findsNothing);
    expect((await phone.binState()).count, count);
    expect(find.text(text.doneTitle), findsOneWidget);
  });

  testWidgets('with Pro, the question shows count and size, and they move', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await start(tester, phone, store: FakeStore(start: ProStatus.pro));
    await openVideos(tester);
    final picks = (await allVideos(phone)).values
        .where((f) => f.tickedInAdvance)
        .toList();
    final count = picks.length;
    final bytes = picks.fold(0, (sum, f) => sum + f.item.bytes);

    await pressMove(tester, text);
    expect(
      find.text(text.videosConfirmTitle(count, text.number(count))),
      findsOneWidget,
    );
    expect(find.text(text.confirmBody(count)), findsOneWidget);
    expect(find.text(text.confirmSize(text.size(bytes))), findsOneWidget);
    await pressMove(tester, text);

    final bin = await phone.binState();
    expect(bin.count, count);
    expect(bin.bytes, bytes);
    // Space is free only once the bin is emptied, and they are called videos.
    expect(
      find.text(
        text.binHoldsVideos(count, text.number(count), text.size(bytes)),
      ),
      findsOneWidget,
    );
    expect(find.text(text.binEmptyNoteVideos), findsOneWidget);
    for (final f in picks) {
      expect((await allVideos(phone)).containsKey(f.item.id), isFalse);
    }
  });

  testWidgets('the bin says images and videos when it holds both', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await start(tester, phone, store: FakeStore(start: ProStatus.pro));
    await openVideos(tester);
    await pressMove(tester, text);
    await pressMove(tester, text);
    final videos = (await phone.binState()).count;
    // Then images, from a shelf.
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    final shelf = find.widgetWithText(ShelfTile, text.shelf(Shelf.goodMorning));
    await tester.ensureVisible(shelf);
    await tester.pumpAndSettle();
    await tester.tap(shelf);
    await tester.pumpAndSettle();
    await pressMove(tester, text);
    await pressMove(tester, text);
    final bin = await phone.binState();
    expect(bin.count, greaterThan(videos));
    expect(
      find.text(
        text.binHoldsMixed(text.number(bin.count), text.size(bin.bytes)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('an engine without videos offers none', (tester) async {
    await start(tester, _PhotosOnly(VideoPhone(videoState: PhotoAccess.full)));
    expect(find.text(text.shelf(Shelf.goodMorning)), findsOneWidget);
    expect(videosTile, findsNothing);
    expect(find.byType(VideosScreen), findsNothing);
  });

  test('the main video sentences', () async {
    final en = await AppText.delegate.load(const Locale('en'));
    expect(en.videosConfirmTitle(1, '1'), 'Move 1 video to the bin?');
    expect(
      en.binHoldsVideos(3, '3', '62 MB'),
      '3 videos are in the bin. Empty it to free 62 MB.',
    );
  });
}

/// An engine that knows only photos.
class _PhotosOnly implements EngineApi {
  _PhotosOnly(this._phone);

  final FakeEngine _phone;

  @override
  Future<PhotoAccess> access() => _phone.access();
  @override
  Future<PhotoAccess> requestAccess() => _phone.requestAccess();
  @override
  Future<void> openSystemSettings() => _phone.openSystemSettings();
  @override
  Stream<ScanProgress> scan({bool fresh = false}) => _phone.scan(fresh: fresh);
  @override
  Future<void> cancelScan() => _phone.cancelScan();
  @override
  Future<List<ShelfSummary>> shelves() => _phone.shelves();
  @override
  Future<List<FestivalSummary>> festivals() => _phone.festivals();
  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) => _phone.findings(
    shelf,
    offset: offset,
    limit: limit,
    festivalKey: festivalKey,
  );
  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) =>
      _phone.thumbnail(id, size: size);
  @override
  Future<BinResult> moveToBin(List<String> ids) => _phone.moveToBin(ids);
  @override
  Future<BinResult> restoreFromBin(List<String> ids) =>
      _phone.restoreFromBin(ids);
  @override
  Future<BinState> binState() => _phone.binState();
  @override
  Future<BinResult> emptyBin() => _phone.emptyBin();
  @override
  Future<void> keep(List<String> ids) => _phone.keep(ids);
  @override
  Future<void> wipeAppData() => _phone.wipeAppData();
}
