import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/routes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';
import 'support/video_phone.dart';
import 'support/visit.dart';

/// What looked wrong on the pictures of the walk through the real app.
class _NoVideos extends VideoPhone {
  _NoVideos() : super(videoState: PhotoAccess.full);

  @override
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) async =>
      const <Finding>[];
}

/// Right after the person allowed photos, it lists none of those it has.
class _LatePhone extends FakeEngine {
  _LatePhone({required this.emptyFor, this.photos = 0})
    : super(startAccess: PhotoAccess.full, count: 300, tick: Duration.zero);

  int emptyFor;

  /// What it does list, and none of them is a forward.
  final int photos;
  int searches = 0;

  @override
  Stream<ScanProgress> scan({bool fresh = false}) {
    searches++;
    if (emptyFor-- <= 0) return super.scan();
    return Stream<ScanProgress>.value(
      ScanProgress(
        stage: ScanStage.done,
        done: photos,
        total: photos,
        foundCount: 0,
        foundBytes: 0,
      ),
    );
  }

  @override
  Future<List<ShelfSummary>> shelves() async =>
      emptyFor >= 0 ? const <ShelfSummary>[] : await super.shelves();
}

void main() {
  setUpAll(loadFonts);
  late AppText text;

  Future<void> open(
    WidgetTester tester,
    String route, {
    Object? to,
    Size size = const Size(360, 740),
    double scale = 1,
    EngineApi? phone,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: phone ?? VideoPhone(),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(route, arguments: to)
        .ignore();
    await tester.pumpAndSettle();
  }

  testWidgets('a page without videos offers nothing to move', (tester) async {
    await open(tester, Routes.videos, phone: _NoVideos());
    expect(find.text(text.videosNone), findsOneWidget);
    expect(moveButton(text), findsNothing);
  });

  testWidgets('on a small phone, Move stands beside the count', (tester) async {
    await open(
      tester,
      Routes.review,
      to: Shelf.goodMorning,
      size: const Size(320, 640),
    );
    final button = tester.getRect(moveButton(text));
    final count = tester.getRect(find.textContaining('images ticked').last);
    expect(count.right, lessThan(button.left));
    expect(button.right, 320 - KitSpace.screen);
  });

  testWidgets('how often an image is there never runs under its tick', (
    tester,
  ) async {
    await open(tester, Routes.review, to: Shelf.copies, scale: 1.5);
    final sign = find.textContaining(' times').first;
    final tile = find.ancestor(of: sign, matching: find.byType(ImageTile));
    expect(
      tester.getRect(sign).right,
      lessThanOrEqualTo(tester.getRect(tile).right - ImageTile.tickRoom),
    );
  });

  testWidgets('on a small phone the reason is in sight under the image', (
    tester,
  ) async {
    for (final scale in <double>[1, 1.5]) {
      await open(
        tester,
        Routes.review,
        to: Shelf.goodMorning,
        size: const Size(320, 640),
        scale: scale,
      );
      await tester.ensureVisible(find.byType(ImageTile).first);
      await tester.pumpAndSettle();
      await tester.longPress(find.byType(ImageTile).first);
      await tester.pumpAndSettle();
      final why = tester.getRect(find.text(text.whyHere));
      final button = tester.getRect(find.byType(KitButton).first);
      expect(why.bottom + KitSpace.xl, lessThan(button.top), reason: '$scale');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a phone that lists no image is asked once more', (tester) async {
    final phone = _LatePhone(emptyFor: 1);
    await open(tester, Routes.settings, phone: phone);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(phone.searches, 2);
    expect(find.text(text.nothingFound), findsNothing);
    expect(find.text(text.scanNothingMoves), findsOneWidget);
  });

  testWidgets('a phone that shows no image is not called clean', (
    tester,
  ) async {
    final phone = _LatePhone(emptyFor: 9);
    await open(tester, Routes.settings, phone: phone);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(phone.searches, 2);
    expect(find.text(text.nothingFound), findsOneWidget);
    expect(find.text(text.calmGalleryClean), findsNothing);
    expect(find.text(text.calmLookAgain), findsOneWidget);
  });

  testWidgets('a phone with photos and no forward is called clean at once', (
    tester,
  ) async {
    final phone = _LatePhone(emptyFor: 9, photos: 12);
    await open(tester, Routes.settings, phone: phone);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(phone.searches, 1);
    expect(find.text(text.calmGalleryClean), findsOneWidget);
  });
}
