import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_tired.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

const Duration tick = Duration(milliseconds: 100);

/// C42 (1): the lens turns as fast as the search goes, rests with it, and
/// stands still on a tired phone.
void main() {
  late AppText text;
  late PretendGallery phone;
  bool? tired = false;

  Future<void> steps(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(tick);
    }
  }

  KitLens lens() => find.byType(KitLens).evaluate().single.widget as KitLens;

  Future<void> search(WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PhoneTired.phone,
      tired == null ? null : (call) async => tired,
    );
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: phone = PretendGallery(
          count: 300,
          startAccess: PhotoAccess.full,
          tick: tick,
        ),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
    await steps(tester, 15);
  }

  testWidgets('turns while the search goes, and rests when it rests', (
    tester,
  ) async {
    tired = false;
    await search(tester);
    expect(lens().speed, greaterThan(0));
    expect(KitStill.of(tester.element(find.byType(KitLens))), isFalse);
    for (final rest in ScanRest.values) {
      phone.rest = rest;
      await steps(tester, 3);
      expect(lens().speed, 0, reason: '$rest');
      phone.rest = null;
      await steps(tester, 3);
      expect(lens().speed, greaterThan(0));
    }
    await steps(tester, 80);
    expect(find.byType(KitLens), findsNothing, reason: 'gone with the search');
  });

  testWidgets('stands still while the phone is tired', (tester) async {
    tired = true;
    await search(tester);
    expect(KitStill.of(tester.element(find.byType(KitLens))), isTrue);
    await steps(tester, 80);
  });

  for (final (setting, asked) in <(String, FakeAccessibilityFeatures)>[
    (
      'Remove animations (Android)',
      const FakeAccessibilityFeatures(disableAnimations: true),
    ),
    (
      'Reduce Motion (iPhone)',
      const FakeAccessibilityFeatures(reduceMotion: true),
    ),
  ]) {
    testWidgets('nothing on the search screen moves with $setting', (
      tester,
    ) async {
      tired = false;
      tester.platformDispatcher.accessibilityFeaturesTestValue = asked;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await search(tester);
      expect(KitStill.of(tester.element(find.byType(KitLens))), isTrue);
      phone.rest = ScanRest.phoneIsHot;
      await steps(tester, 8);
      expect(tester.binding.transientCallbackCount, 0);
      phone.rest = null;
      await steps(tester, 80);
    });
  }

  testWidgets('stands still until the phone answers', (tester) async {
    tired = null;
    await search(tester);
    expect(KitStill.of(tester.element(find.byType(KitLens))), isTrue);
    await steps(tester, 80);
  });
}
