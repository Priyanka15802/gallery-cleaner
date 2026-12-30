import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/rating_question.dart';
import 'package:app/src/widgets/kept_photo_card.dart';
import 'package:app/src/widgets/rating_card.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/memory_phone.dart';
import 'support/move.dart';

/// A phone that cannot write anything down.
class _Full implements PhoneNotes {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String? value) async => throw Exception();

  @override
  Future<void> forgetAll() async {}
}

void main() {
  final start = DateTime(2027, 1, 10);

  group('how often it comes', () {
    late DateTime today;
    late MemoryNotes notes;
    late RatingQuestion question;

    setUp(() {
      today = start;
      notes = MemoryNotes();
      question = RatingQuestion(notes, () => today);
    });

    /// One clean, and the question if it is due.
    Future<bool> clean({bool allWell = true}) async =>
        await question.cleaned(allWell: allWell) && await question.asking();

    test('after the third clean, and not before', () async {
      expect(
        <bool>[for (var i = 0; i < 6; i++) await clean()],
        <bool>[false, false, true, false, false, false],
      );
    });

    test('once more after half a year, and never a third time', () async {
      for (var i = 0; i < 3; i++) {
        await clean();
      }
      today = start.add(const Duration(days: 179));
      expect(await clean(), isFalse);
      today = start.add(const Duration(days: 180));
      expect(await clean(), isTrue);
      for (var year = 1; year < 5; year++) {
        today = start.add(Duration(days: 180 + 365 * year));
        expect(await clean(), isFalse);
      }
    });

    test('never after something failed, but after the next one', () async {
      await clean();
      await clean();
      expect(await clean(allWell: false), isFalse);
      expect(await clean(allWell: false), isFalse);
      expect(await clean(), isTrue);
    });

    test('never again for someone who went to rate', () async {
      for (var i = 0; i < 3; i++) {
        await clean();
      }
      await question.rated();
      today = start.add(const Duration(days: 1000));
      expect(await clean(), isFalse);
    });

    test('a clock that was set back brings nothing early', () async {
      for (var i = 0; i < 3; i++) {
        await clean();
      }
      today = start.subtract(const Duration(days: 1000));
      expect(await clean(), isFalse);
    });

    test('nobody is asked when it cannot be written down', () async {
      question = RatingQuestion(_Full(), () => today);
      for (var i = 0; i < 5; i++) {
        expect(await clean(), isFalse);
      }
      expect(await question.asking(), isFalse);
    });
  });

  group('on Done', () {
    late AppText text;
    late MemoryNotes notes;

    /// What the app asked the phone's store.
    late List<String> asked;
    var opens = true;

    Future<void> openDone(
      WidgetTester tester, {
      int moved = 20,
      int failed = 0,
      int cleansBefore = 2,
      bool proShown = true,
    }) async {
      tester.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      asked = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(PhoneShop.phone, (call) async {
          asked.add(call.method);
          return opens;
        });
      addTearDown(
        () => messenger.setMockMethodCallHandler(PhoneShop.phone, null),
      );
      text = await AppText.delegate.load(const Locale('en'));
      notes = MemoryNotes();
      if (proShown) await notes.write('pro_card_shown', 'yes');
      await notes.write('cleans', '$cleansBefore');
      await tester.pumpWidget(
        GalleryApp(
          engine: PretendGallery(count: 20, tick: Duration.zero),
          store: FakeStore(),
          notes: notes,
          locale: const Locale('en'),
          now: () => start,
        ),
      );
      await tester.pumpAndSettle();
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed(
            '/done',
            arguments: BinResult(
              changedIds: <String>[for (var i = 0; i < moved; i++) '$i'],
              failedIds: <String>[for (var i = 0; i < failed; i++) 'f$i'],
              bytes: 1000,
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
    }

    Finder button(String label) => find.widgetWithText(KitButton, label);

    Future<void> tap(WidgetTester tester, String label) async {
      await tester.ensureVisible(button(label));
      await tester.pumpAndSettle();
      await tester.tap(button(label));
      await tester.pumpAndSettle();
    }

    setUp(() => opens = true);

    testWidgets('Rate opens the store, and the question is gone for good', (
      tester,
    ) async {
      await openDone(tester);
      expect(find.text(text.ratingAsk(text.appName)), findsOneWidget);
      expect(asked, isEmpty);
      final back = tester.getRect(button(text.backToShelves));
      await tap(tester, text.ratingYes);
      expect(asked, <String>['page']);
      expect(button(text.ratingYes).hitTestable(), findsNothing);
      expect(tester.getRect(button(text.backToShelves)), back);
      expect(await notes.read('rating_asked_times'), '2');
    });

    testWidgets('Not now opens nothing', (tester) async {
      await openDone(tester);
      await tap(tester, text.ratingNo);
      expect(asked, isEmpty);
      expect(button(text.ratingNo).hitTestable(), findsNothing);
      expect(await notes.read('rating_asked_times'), '1');
    });

    testWidgets('says so when no store opens, and stays', (tester) async {
      opens = false;
      await openDone(tester);
      await tap(tester, text.ratingYes);
      expect(find.text(text.remindersFailed), findsOneWidget);
      expect(button(text.ratingYes), findsOneWidget);
    });

    testWidgets('is not there after a failure, beside Pro, without a move '
        'or too early', (tester) async {
      for (final open in <Future<void> Function()>[
        () => openDone(tester, failed: 1),
        () => openDone(tester, proShown: false),
        () => openDone(tester, moved: 0),
        () => openDone(tester, cleansBefore: 1),
      ]) {
        await open();
        expect(find.text(text.doneTitle), findsOneWidget);
        expect(find.byType(RatingCard), findsNothing);
        expect(await notes.read('rating_asked_times'), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });

    // B44. The photo waits for the next clean.
    testWidgets('never beside an own photo, and goes first', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      text = await AppText.delegate.load(const Locale('en'));
      notes = MemoryNotes();
      await notes.write('pro_card_shown', 'yes');
      await notes.write('cleans', '2');
      await tester.pumpWidget(
        GalleryApp(
          engine: MemoryPhone(own: 1),
          store: FakeStore(start: ProStatus.pro),
          notes: notes,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, text.welcomeButton);
      for (final (shelf, question) in <(Shelf, bool)>[
        (Shelf.goodMorning, true),
        (Shelf.copies, false),
      ]) {
        final tile = find.widgetWithText(ShelfTile, text.shelf(shelf));
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();
        await pressMove(tester, text);
        await tester.tap(moveButton(text).last);
        await tester.pumpAndSettle();
        expect(find.text(text.doneTitle), findsOneWidget);
        expect(
          find.byType(RatingCard),
          question ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(KeptPhotoCard),
          question ? findsNothing : findsOneWidget,
        );
        await tap(tester, text.backToShelves);
      }
    });

    // Guideline 5.6.1 allows no words of our own.
    testWidgets('an iPhone asks by itself, after a moment', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await openDone(tester);
        await tester.pump(const Duration(seconds: 3));
        expect(find.byType(RatingCard), findsNothing);
        expect(asked, <String>['ask']);
        expect(await notes.read('rating_asked_times'), '1');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('an iPhone does not ask someone who has moved on', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await openDone(tester);
        await tap(tester, text.shareOffer);
        await tester.pump(const Duration(seconds: 5));
        expect(asked, isEmpty);
        expect(await notes.read('rating_asked_times'), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
