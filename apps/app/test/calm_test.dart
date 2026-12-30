import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';
import 'support/quiet_phone.dart';

void main() {
  late AppText text;
  final felt = <Object?>[];

  Future<void> open(WidgetTester tester, EngineApi engine) async {
    felt.clear();
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      },
    );
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: engine,
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder calm(String title) => find.widgetWithText(CalmNote, title);

  testWidgets('nothing found: says so calmly and can look again', (
    tester,
  ) async {
    await open(tester, QuietPhone());
    expect(calm(text.nothingFound), findsOneWidget);
    // Not a single image: the phone may not have answered yet.
    expect(find.text(text.calmGalleryClean), findsNothing);
    await tap(tester, find.text(text.calmLookAgain));
    expect(calm(text.nothingFound), findsOneWidget);
  });

  testWidgets('nothing in the shared photos: does not call it all clean', (
    tester,
  ) async {
    await open(tester, QuietPhone(startAccess: PhotoAccess.selectedOnly));
    expect(calm(text.nothingFoundSelected), findsOneWidget);
    expect(find.text(text.calmGalleryClean), findsNothing);
    expect(find.text(text.permissionAllowAll), findsOneWidget);
  });

  testWidgets('a failed search: nothing changed, and trying again works', (
    tester,
  ) async {
    final phone = QuietPhone(count: 300, broken: true);
    await open(tester, phone);
    expect(calm(text.scanFailed), findsOneWidget);
    expect(find.text(text.calmNothingChanged), findsOneWidget);
    phone.broken = false;
    await tap(tester, find.text(text.tryAgain));
    expect(find.byType(CalmNote), findsNothing);
    expect(find.text(text.shelf(Shelf.goodMorning)), findsOneWidget);
  });

  testWidgets('a shelf that cannot be read can be tried again', (tester) async {
    final phone = QuietPhone(count: 300);
    await open(tester, phone);
    phone.broken = true;
    await tap(tester, find.text(text.shelf(Shelf.goodMorning)));
    expect(calm(text.scanFailed), findsOneWidget);
    phone.broken = false;
    await tap(tester, find.text(text.tryAgain));
    expect(find.byType(CalmNote), findsNothing);
    expect(find.byType(ImageTile), findsWidgets);
  });

  testWidgets('the bin: empty, and when the phone does not answer', (
    tester,
  ) async {
    final phone = QuietPhone();
    await open(tester, phone);
    await tap(tester, find.widgetWithText(TextButton, text.binTitle));
    expect(calm(text.binNothing), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    phone.broken = true;
    await tap(tester, find.widgetWithText(TextButton, text.binTitle));
    expect(calm(text.binUnknown), findsOneWidget);
    phone.broken = false;
    await tap(tester, find.text(text.tryAgain));
    expect(calm(text.binNothing), findsOneWidget);
  });

  for (final saysNo in <bool>[false, true]) {
    testWidgets(
      saysNo ? 'saying no is not felt as an error' : 'a move can be felt',
      (tester) async {
        final phone = QuietPhone(count: 300)..personSaysNo = saysNo;
        await open(tester, phone);
        await tap(tester, find.text(text.shelf(Shelf.goodMorning)));
        await tap(tester, moveButton(text));
        expect(felt, isEmpty);
        await tap(tester, moveButton(text).last);
        expect(felt, <String>[
          if (!saysNo) 'HapticFeedbackType.successNotification',
        ]);
      },
    );
  }
}
