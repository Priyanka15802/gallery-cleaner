import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const Locale english = Locale('en');
const Locale hindi = Locale('hi');

PretendGallery gallery({
  PhotoAccess answer = PhotoAccess.full,
  PhotoAccess startAccess = PhotoAccess.notAsked,
  Duration tick = Duration.zero,
}) => PretendGallery(
  count: 300,
  tick: tick,
  answer: answer,
  startAccess: startAccess,
);

Future<AppText> open(
  WidgetTester tester,
  FakeEngine engine, {
  Locale locale = english,
}) async {
  await tester.pumpWidget(
    GalleryApp(engine: engine, store: FakeStore(), locale: locale),
  );
  await tester.pumpAndSettle();
  return AppText.delegate.load(locale);
}

Future<void> tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<AppText> openShelves(
  WidgetTester tester,
  FakeEngine engine, {
  Locale locale = english,
}) async {
  final text = await open(tester, engine, locale: locale);
  await tap(tester, text.welcomeButton);
  await tap(tester, text.permissionButton);
  return text;
}

/// From the shelves to Done, with everything the shelf ticked in advance.
Future<BinState> clear(
  WidgetTester tester,
  AppText text,
  FakeEngine engine,
  Shelf shelf,
) async {
  await tap(tester, text.shelf(shelf));
  await tap(tester, text.reviewMove);
  await tester.tap(find.widgetWithText(FilledButton, text.reviewMove).last);
  await tester.pumpAndSettle();
  return engine.binState();
}

void main() {
  for (final locale in <Locale>[english, hindi]) {
    testWidgets('walks from Welcome to Done in ${locale.languageCode}', (
      tester,
    ) async {
      final engine = gallery();
      final text = await openShelves(tester, engine, locale: locale);
      final before = (await engine.shelves()).firstWhere(
        (s) => s.shelf == Shelf.goodMorning,
      );

      final bin = await clear(tester, text, engine, Shelf.goodMorning);
      expect(bin.count, before.tickedCount);
      final size = text.size(bin.bytes);
      expect(
        find.text(text.binHolds(bin.count, text.number(bin.count), size)),
        findsOneWidget,
      );
      expect(find.text(text.binFreed(size)), findsNothing);

      await tap(tester, text.binEmptyNow);
      expect(find.text(text.binFreed(size)), findsOneWidget);
      expect((await engine.binState()).count, 0);

      await tap(tester, text.backToShelves);
      expect(find.text(text.shelvesTitle), findsOneWidget);
    });
  }

  testWidgets('the language button changes the words at once', (tester) async {
    final text = await open(tester, gallery());
    final other = await AppText.delegate.load(hindi);
    await tap(tester, text.otherLanguage);
    expect(find.text(other.welcomeLine), findsOneWidget);
  });

  testWidgets('settings show which language is chosen', (tester) async {
    final text = await openShelves(tester, gallery());
    final other = await AppText.delegate.load(hindi);
    await tester.tap(find.byTooltip(text.settingsTitle));
    await tester.pumpAndSettle();
    await tap(tester, text.settingsPhoneLanguage);
    expect(
      tester
          .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
          .groupValue,
      '',
    );
    await tap(tester, 'हिन्दी');
    expect(find.text(other.settingsTitle), findsOneWidget);
  });

  testWidgets('refused and blocked photos stay on the permission screen', (
    tester,
  ) async {
    final text = await openShelves(tester, gallery(answer: PhotoAccess.denied));
    expect(find.text(text.permissionDenied), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await openShelves(tester, gallery(answer: PhotoAccess.blocked));
    expect(find.text(text.permissionOpenSettings), findsOneWidget);
  });

  testWidgets('a person who gave access before skips the question', (
    tester,
  ) async {
    final text = await open(tester, gallery(startAccess: PhotoAccess.full));
    await tap(tester, text.welcomeButton);
    expect(find.text(text.shelvesTitle), findsOneWidget);
  });

  testWidgets('a scan can be stopped and continued', (tester) async {
    const tick = Duration(milliseconds: 100);
    final text = await open(tester, gallery(tick: tick));
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.permissionButton));
    for (var i = 0; i < 15; i++) {
      await tester.pump(tick);
    }
    await tester.tap(find.text(text.scanStop));
    await tester.pumpAndSettle();
    expect(find.text(text.scanStopped), findsOneWidget);
    expect(find.byType(ListTile), findsWidgets);

    await tester.tap(find.text(text.scanContinue));
    await tester.pump();
    expect(find.text(text.scanStopped), findsNothing);
    expect(find.text(text.scanStop), findsOneWidget);
    for (var i = 0; i < 70; i++) {
      await tester.pump(tick);
    }
    await tester.pumpAndSettle();
    expect(find.text(text.scanStop), findsNothing);
    expect(find.text(text.scanContinue), findsNothing);
  });

  testWidgets('devotional and unsure images start unticked', (tester) async {
    final text = await openShelves(tester, gallery());
    for (final shelf in <Shelf>[Shelf.devotional, Shelf.notSure]) {
      await tap(tester, text.shelf(shelf));
      expect(find.textContaining(text.reviewPicked(0, '0')), findsOneWidget);
      final move = find.widgetWithText(FilledButton, text.reviewMove);
      expect(tester.widget<FilledButton>(move).onPressed, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    await tap(tester, text.shelf(Shelf.protected));
    expect(find.text(text.reviewMove), findsNothing);
  });

  testWidgets('holding an image says why it is here', (tester) async {
    final text = await openShelves(tester, gallery());
    await tap(tester, text.shelf(Shelf.goodMorning));
    await tester.longPress(find.byType(Image).first);
    await tester.pumpAndSettle();
    expect(find.text(text.whyHere), findsOneWidget);
    expect(find.text(text.reasonGreetingText), findsOneWidget);
  });

  testWidgets('a Pro shelf opens Pro first and clears after buying', (
    tester,
  ) async {
    final engine = gallery();
    final text = await openShelves(tester, engine);
    await tap(tester, text.shelf(Shelf.quotes));
    await tap(tester, text.reviewMove);
    expect((await engine.binState()).count, 0);
    await tap(tester, text.proBuy('₹199.00'));
    expect(find.text(text.proOwned), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, text.reviewMove);
    expect(find.text(text.cancel), findsOneWidget);
  });

  testWidgets('saying no in the phone\'s own box moves nothing', (
    tester,
  ) async {
    final engine = gallery()..personSaysNo = true;
    final text = await openShelves(tester, engine);
    final bin = await clear(tester, text, engine, Shelf.goodMorning);
    expect(bin.count, 0);
    expect(find.text(text.moveCancelled), findsOneWidget);
    expect(find.text(text.doneTitle), findsNothing);
  });

  testWidgets('the bin brings everything back', (tester) async {
    final engine = gallery();
    final text = await openShelves(tester, engine);
    final bin = await clear(tester, text, engine, Shelf.goodMorning);
    expect(bin.count, greaterThan(0));
    await tap(tester, text.backToShelves);
    await tester.tap(find.byTooltip(text.binTitle));
    await tester.pumpAndSettle();
    await tap(tester, text.binRestoreAll);
    expect((await engine.binState()).count, 0);
    expect(find.text(text.binNothing), findsOneWidget);
  });

  testWidgets('an iPhone shows steps instead of buttons', (tester) async {
    final engine = gallery();
    final text = await open(tester, engine);
    await tap(tester, text.welcomeButton);
    expect(find.text(text.permissionNoInternet), findsNothing);
    await tap(tester, text.permissionButton);
    await clear(tester, text, engine, Shelf.goodMorning);
    expect(find.text(text.binStepsEmpty), findsOneWidget);
    expect(find.text(text.binEmptyNow), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
