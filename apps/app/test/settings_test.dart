import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/brand.g.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/app_settings.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

late AppText text;

Future<void> start(
  WidgetTester tester, {
  EngineApi? engine,
  PhoneNotes? notes,
  StoreApi? store,
  Locale? locale = const Locale('en'),
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  text = await AppText.delegate.load(locale ?? const Locale('en'));
  await tester.pumpWidget(
    GalleryApp(
      key: UniqueKey(),
      engine: engine ?? gallery(),
      store: store ?? FakeStore(),
      notes: notes,
      locale: locale,
    ),
  );
  await tester.pumpAndSettle();
}

PretendGallery gallery({Duration tick = Duration.zero}) =>
    PretendGallery(count: 300, tick: tick, startAccess: PhotoAccess.full);

Future<void> openSettings(WidgetTester tester) async {
  await tap(tester, button(text.welcomeButton));
  await tester.tap(find.byTooltip(text.settingsTitle));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    // The list builds only what is near, so look from the top.
    final list = find.byType(Scrollable).last;
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pump();
  }
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      150,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder button(String label) => find.widgetWithText(KitButton, label);

double sizeOf(WidgetTester tester) =>
    MediaQuery.textScalerOf(tester.element(find.byType(Scaffold).last))
        .scale(10);

void main() {
  testWidgets('language and text size are remembered after a restart', (
    tester,
  ) async {
    final notes = MemoryNotes();
    await start(tester, notes: notes, locale: null);
    await openSettings(tester);
    await tap(tester, find.text(text.settingsLargest));
    expect(sizeOf(tester), 15);
    await tap(tester, find.text('हिन्दी'));
    text = await AppText.delegate.load(const Locale('hi'));
    expect(find.text(text.settingsTitle), findsOneWidget);

    await start(tester, notes: notes, locale: null);
    text = await AppText.delegate.load(const Locale('hi'));
    expect(find.text(text.welcomeBack), findsOneWidget);
    expect(sizeOf(tester), 15);

    await openSettings(tester);
    await tap(tester, find.text(text.settingsPhoneSize));
    await tap(tester, find.text(text.settingsPhoneLanguage));
    expect(await notes.read('settings_language'), isNull);
    expect(await notes.read('settings_text_size'), isNull);
    expect(sizeOf(tester), 10);
  });

  test('text grows with the phone, up to double, and never shrinks', () {
    const normal = TextScaler.noScaling;
    expect(LargerText(normal, 1).scale(10), 10);
    expect(LargerText(normal, 1.5).scale(10), 15);
    expect(LargerText(const TextScaler.linear(1.6), 1.5).scale(10), 20);
    expect(LargerText(const TextScaler.linear(3), 1.5).scale(10), 30);
  });

  test('past double, headings grow less than text, as on an iPhone', () {
    final largest = LargerText(const TextScaler.linear(3.1), 1);
    expect(largest.scale(17), closeTo(52.7, 0.001));
    expect(largest.scale(28), closeTo(58.2, 0.001));
    // Never less than double, and never smaller than a smaller size.
    expect(largest.scale(56), 112);
    for (var size = 1.0; size < 100; size++) {
      expect(largest.scale(size), greaterThanOrEqualTo(size * 2));
      expect(largest.scale(size), greaterThan(largest.scale(size - 1)));
    }
    final double = LargerText(const TextScaler.linear(2), 1);
    expect(double.scale(30), 60);
  });

  test('keeps the sizes of a phone that enlarges small letters more', () {
    const phone = _CurvedScaler();
    final same = LargerText(phone, 1);
    for (final size in <double>[0, 8, 13, 14.5, 16, 24, 57, 100, 140]) {
      expect(same.scale(size), closeTo(phone.scale(size), 0.001));
    }
    expect(same, LargerText(phone, 1));
    expect(same, isNot(LargerText(const TextScaler.linear(2), 1)));
  });

  group('restore purchase', () {
    for (final (outcome, answer) in <(PurchaseOutcome, String? Function())>[
      (PurchaseOutcome.alreadyOwned, () => text.proOwned),
      (PurchaseOutcome.pending, () => text.proPending),
      (PurchaseOutcome.unavailable, () => text.proNotFound),
      (PurchaseOutcome.failed, () => text.proUnavailable),
      (PurchaseOutcome.cancelled, () => null),
    ]) {
      testWidgets('says what happened: ${outcome.name}', (tester) async {
        await start(tester, store: _Store(outcome));
        await openSettings(tester);
        await tap(tester, find.text(text.proRestore));
        final answers = <String>[
          text.proOwned,
          text.proPending,
          text.proNotFound,
          text.proUnavailable,
        ];
        for (final words in answers) {
          expect(
            find.text(words),
            words == answer() ? findsOneWidget : findsNothing,
          );
        }
      });
    }

    testWidgets('is not offered to someone who has Pro', (tester) async {
      await start(tester, store: FakeStore(start: ProStatus.pro));
      await openSettings(tester);
      await tester.scrollUntilVisible(
        find.text(text.eraseTitle),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(text.proRestore), findsNothing);
    });
  });

  group("erase this app's data", () {
    testWidgets('asks first, and Cancel changes nothing', (tester) async {
      final engine = gallery();
      await start(tester, engine: engine);
      await openSettings(tester);
      await tap(tester, find.text(text.eraseTitle));
      expect(find.textContaining(text.eraseWhat), findsOneWidget);
      expect(find.textContaining(text.erasePro), findsNothing);
      await tap(tester, button(text.cancel));
      expect(await engine.shelves(), isNotEmpty);
      expect(find.text(text.settingsTitle), findsOneWidget);
    });

    testWidgets('forgets everything and starts at Welcome', (tester) async {
      final engine = gallery();
      final notes = MemoryNotes();
      await notes.write('moved_to_bin', 'a');
      await notes.write('anything_else', 'yes');
      await start(tester, engine: engine, notes: notes);
      await openSettings(tester);
      await tap(tester, find.text(text.settingsLarge));
      await tap(tester, find.text(text.eraseTitle));
      await tap(tester, button(text.eraseNow));

      expect(find.text(text.welcomeLine), findsOneWidget);
      expect(find.text(text.eraseDone), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect(await engine.shelves(), isEmpty);
      expect(await notes.read('moved_to_bin'), isNull);
      expect(await notes.read('anything_else'), isNull);
      expect(await notes.read('settings_text_size'), isNull);
      expect(sizeOf(tester), 10);

      // And the app works again from there.
      await tester.tap(button(text.welcomeButton));
      await tester.pumpAndSettle();
      expect(await engine.shelves(), isNotEmpty);
    });

    testWidgets('stops a running scan first', (tester) async {
      final engine = gallery(tick: const Duration(milliseconds: 100));
      await start(tester, engine: engine);
      await tester.tap(button(text.welcomeButton));
      Future<void> wait(int steps) async {
        for (var i = 0; i < steps; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await wait(12);
      expect(await engine.shelves(), isNotEmpty);
      await tester.tap(find.byTooltip(text.settingsTitle));
      await wait(8);
      await tester.scrollUntilVisible(
        find.text(text.eraseTitle),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text(text.eraseTitle));
      await wait(2);
      await tester.tap(find.text(text.eraseTitle));
      await wait(8);
      await tester.tap(button(text.eraseNow));
      await tester.pumpAndSettle();
      expect(find.text(text.welcomeLine), findsOneWidget);
      expect(await engine.shelves(), isEmpty);
    });

    testWidgets('tells about images in the bin and offers to go there', (
      tester,
    ) async {
      final engine = gallery();
      await tester.runAsync(() async {
        await engine.scan().drain<void>();
        final some = await engine.findings(Shelf.goodMorning, limit: 3);
        await engine.moveToBin(<String>[for (final f in some) f.item.id]);
      });
      await start(
        tester,
        engine: engine,
        store: FakeStore(start: ProStatus.pro),
      );
      await openSettings(tester);
      await tap(tester, find.text(text.eraseTitle));
      expect(find.textContaining(text.eraseBin(3, '3')), findsOneWidget);
      expect(find.textContaining(text.erasePro), findsOneWidget);
      await tap(tester, button(text.eraseOpenBin));
      expect(find.text(text.binTitle), findsOneWidget);
      expect(await engine.shelves(), isNotEmpty);
    });

    testWidgets('says so when it did not work', (tester) async {
      final engine = _CannotErase();
      await start(tester, engine: engine);
      await openSettings(tester);
      await tap(tester, find.text(text.eraseTitle));
      await tap(tester, button(text.eraseNow));
      expect(find.text(text.eraseFailed), findsOneWidget);
      expect(find.text(text.settingsTitle), findsOneWidget);
    });
  });

  testWidgets('shows how it works, the licences and the version', (
    tester,
  ) async {
    await start(tester);
    await openSettings(tester);
    await tap(tester, find.text(text.howTitle));
    expect(find.textContaining(text.howLook), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text(text.privacyTitle));
    expect(find.textContaining('we have no server'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text(text.settingsVersion));
    expect(find.text(Brand.version), findsOneWidget);
    await tap(tester, find.text(text.settingsLicences));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets(
    "How it works names the app's Bin on Android only",
    (tester) async {
      await start(tester);
      await openSettings(tester);
      await tap(tester, find.text(text.howTitle));
      await tester.scrollUntilVisible(
        find.textContaining(text.howBin),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        find.textContaining(text.howBinHere),
        defaultTargetPlatform == TargetPlatform.android
            ? findsOneWidget
            : findsNothing,
      );
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  for (final language in <String>['en', 'hi', 'mr']) {
    testWidgets('nothing is cut off at double text size in $language', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await start(tester, locale: Locale(language));
      await openSettings(tester);
      await tap(tester, find.text(text.eraseTitle));
      await tap(tester, button(text.cancel));
      await tap(tester, find.text(text.howTitle));
      await tester.scrollUntilVisible(
        find.text('${text.howBin} ${text.howBinHere}'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

class _Store extends FakeStore {
  _Store(this.outcome);

  final PurchaseOutcome outcome;

  @override
  Future<PurchaseOutcome> restore() async => outcome;
}

class _CannotErase extends PretendGallery {
  _CannotErase()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  @override
  Future<void> wipeAppData() async => throw Exception('no');
}

/// Like Android 14 at a large text size: twice for small letters, less and
/// less for larger ones, and nothing more from 100 on.
class _CurvedScaler extends TextScaler {
  const _CurvedScaler();

  @override
  double scale(double fontSize) => fontSize <= 20
      ? fontSize * 2
      : fontSize >= 100
      ? fontSize
      : 40 + (fontSize - 20) * 60 / 80;

  @override
  double get textScaleFactor => 2;
}
