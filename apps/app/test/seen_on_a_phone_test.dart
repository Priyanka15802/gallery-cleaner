import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/routes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/video_phone.dart';
import 'support/visit.dart';

/// What looked wrong on the pictures of the walk through the real app.
class _NoVideos extends VideoPhone {
  _NoVideos() : super(videoState: PhotoAccess.full);

  @override
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) async =>
      const <Finding>[];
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
    expect(find.widgetWithText(KitButton, text.reviewMove), findsNothing);
  });

  testWidgets('on a small phone, Move stands beside the count', (tester) async {
    await open(
      tester,
      Routes.review,
      to: Shelf.goodMorning,
      size: const Size(320, 640),
    );
    final button = tester.getRect(
      find.widgetWithText(KitButton, text.reviewMove),
    );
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
      await tester.longPress(find.byType(ImageTile).first);
      await tester.pumpAndSettle();
      final why = tester.getRect(find.text(text.whyHere));
      final button = tester.getRect(find.byType(KitButton).first);
      expect(why.bottom + KitSpace.xl, lessThan(button.top), reason: '$scale');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
