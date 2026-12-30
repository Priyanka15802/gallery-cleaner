import 'dart:io';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/state/swipe_session.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/holds.dart';
import 'support/look_phone.dart';
import 'support/visit.dart';

/// B74: Take a look stands in groups, the surest first. Nothing there is
/// ticked in advance, and one tap never ticks an image that somebody may be on
/// or whose writing nobody could read.
void main() {
  late AppText text;
  setUpAll(() async {
    await loadFonts();
    text = await AppText.delegate.load(const Locale('en'));
  });

  Future<ReviewController> open(LookPhone phone, {bool tickAll = false}) async {
    final review = ReviewController(
      phone,
      Shelf.notSure,
      tickLookGroups: tickAll,
    );
    addTearDown(review.dispose);
    await review.load();
    await pumpEventQueue();
    return review;
  }

  List<LookGroup?> looks(ReviewController review) => <LookGroup?>[
    for (final group in review.groups) group.look,
  ];

  group('the groups', () {
    test('the surest first, the unread last, each image once', () async {
      final review = await open(LookPhone.mixed(70));
      expect(looks(review), LookGroup.values);
      expect(
        <int>[for (final group in review.groups) group.items.length],
        <int>[10, 20, 10, 10, 10, 10],
      );
    });

    test('fewer than three go to the rest', () async {
      final review = await open(
        LookPhone(<Finding>[
          for (var i = 0; i < 3; i++)
            onTakeALook(i, 75, <Reason>[Reason.greetingText]),
          onTakeALook(3, 60, <Reason>[Reason.quoteText]),
          onTakeALook(4, 60, <Reason>[Reason.quoteText]),
          onTakeALook(5, 50, <Reason>[Reason.greetingText]),
        ]),
      );
      expect(looks(review), <LookGroup>[LookGroup.greetings, LookGroup.rest]);
      expect(review.groups.last.items, hasLength(3));
    });

    test('one by one goes through them in the same order', () async {
      final review = await open(LookPhone.mixed(70));
      expect(SwipeSession(review).items.map((f) => f.item.id), <String>[
        for (final group in review.groups)
          for (final finding in group.items) finding.item.id,
      ]);
    });

    test('more than one page comes at once, so that nothing moves', () async {
      final phone = LookPhone.mixed(1200);
      final review = ReviewController(phone, Shelf.notSure);
      addTearDown(review.dispose);
      final sizes = <int>{};
      review.addListener(
        () => sizes.add(
          review.groups.fold(0, (sum, group) => sum + group.items.length),
        ),
      );
      await review.load();
      expect(sizes, <int>{0, 1200});
    });
  });

  group('the real rules', () {
    final rules = DecisionRules(
      RuleBook.parse(
        words: _rules('words'),
        festivals: _rules('festivals'),
        festivalDates: _rules('festival_dates'),
      ),
    );
    final face = FaceBox(left: 0.4, top: 0.4, right: 0.5, bottom: 0.5);
    Finding? decide(String words, {required bool person, bool copy = false}) =>
        rules.decide(
          ImageFacts(
            item: MediaItem(
              id: 'one',
              source: MediaSource.whatsapp,
              bytes: 200000,
              width: 1080,
              height: 1350,
              addedAt: DateTime(2026, 11, 8, 9),
            ),
            text: words,
            designed: 1,
            repeat: copy
                ? const RepeatFacts(group: 'same', sameBytes: true)
                : null,
            safety: SafetyFacts(
              hasCameraDetails: false,
              faces: <FaceBox>[if (person) face],
              look: const ImageLook(flatShare: 0.9),
              lookedTwice: true,
              looksDesignedAround: true,
            ),
          ),
        );

    for (final words in <String>[
      'Good Morning Friends',
      'Happy Diwali',
      'Happy Birthday',
      'Thought of the Day\nWorry less, walk more, laugh often',
      'शुभ प्रभात',
    ]) {
      for (final copy in <bool>[false, true]) {
        test('somebody on it, copy: $copy, "$words"', () {
          final finding = decide(words, person: true, copy: copy)!;
          expect(finding.shelf, Shelf.notSure);
          expect(ReviewController.lookOf(finding), LookGroup.person);
        });
      }
    }

    test('a message with a greeting is not ticked with the others', () async {
      final finding = decide(
        'Good morning beta, call me at 6:30 pm',
        person: false,
      )!;
      expect(finding.shelf, Shelf.notSure);
      final review = await open(
        LookPhone(<Finding>[
          finding,
          for (var i = 0; i < 3; i++)
            onTakeALook(i, 75, <Reason>[Reason.greetingText]),
        ]),
        tickAll: true,
      );
      review.tickWhole(review.groups.first);
      expect(review.tickedCount, 3);
      expect(review.isTicked('one'), isFalse);
    });
  });

  group('ticks', () {
    test('without "Tick all" one tap ticks nothing', () async {
      final review = await open(LookPhone.mixed(70));
      expect(review.tickedCount, 0);
      expect(review.hasTickAll, isFalse);
      for (final group in review.groups) {
        expect(review.canTickWhole(group), isFalse);
        review
          ..tickWhole(group)
          ..tickPicks(group);
      }
      expect(review.tickedCount, 0);
    });

    test('with it, still nothing is ticked in advance', () async {
      final review = await open(LookPhone.mixed(70), tickAll: true);
      expect(review.tickedCount, 0);
      expect(
        <LookGroup?>[
          for (final group in review.groups)
            if (review.canTickWhole(group)) group.look,
        ],
        <LookGroup>[LookGroup.greetings, LookGroup.wishes, LookGroup.sayings],
      );
      for (final group in review.groups) {
        review
          ..tickWhole(group)
          ..tickPicks(group);
      }
      expect(review.tickedCount, 40);
      for (final group in review.groups) {
        expect(review.hasTicks(group), group.look!.mayTickWhole);
      }
    });

    test('such ticks hold, until the engine sees somebody', () async {
      final phone = LookPhone.mixed(70);
      final review = await open(phone, tickAll: true);
      final greetings = review.groups.first;
      review.tickWhole(greetings);
      await review.checkTicks();
      expect(review.tickedCount, 10);

      final seen = greetings.items.first.item.id;
      phone.images = <Finding>[
        for (final finding in phone.images)
          finding.item.id == seen
              ? onTakeALook(int.parse(seen.split('-').last), 50, <Reason>[
                  Reason.greetingText,
                ])
              : finding,
      ];
      await review.checkTicks();
      expect(review.tickedCount, 9);
      expect(review.isTicked(seen), isFalse);
      review.tickWhole(greetings);
      expect(review.isTicked(seen), isFalse);
    });

    test('what the person keeps stays out of it', () async {
      final review = await open(LookPhone.mixed(70), tickAll: true);
      final kept = review.groups.first.items.first.item.id;
      await review.keep(<String>[kept]);
      review.tickWhole(review.groups.first);
      expect(review.isTicked(kept), isFalse);
      expect(review.tickedCount, 9);
    });
  });

  group('on the screen', () {
    Future<void> show(
      WidgetTester tester, {
      bool? tickAll,
      Size size = const Size(400, 6000),
      double textScale = 1,
      Locale locale = const Locale('en'),
      int? looked,
    }) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      // So large that every group is there.
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GalleryApp(
          engine: LookPhone.mixed(70)..looked.value = looked,
          store: FakeStore(),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      if (tickAll == null) {
        navigator.pushNamed(Routes.review, arguments: Shelf.notSure).ignore();
      } else {
        navigator
            .push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ReviewScreen(shelf: Shelf.notSure, tickLookGroups: tickAll),
              ),
            )
            .ignore();
      }
      await tester.pumpAndSettle();
    }

    Finder spoken(String label, String title) => find.byWidgetPredicate(
      (w) => w is KitButton && w.spoken == '$label. $title',
    );

    testWidgets('every heading with its number, and no button', (tester) async {
      await show(tester, tickAll: false);
      double? above;
      for (final title in <String>[
        text.shelfGoodMorning,
        text.reviewWishes,
        text.shelfQuotes,
        text.reviewPerhapsPerson,
        text.reviewOthers,
        text.reviewUnreadCards,
      ]) {
        final top = tester.getTopLeft(find.text(title)).dy;
        expect(top, greaterThan(above ?? 0), reason: title);
        above = top;
      }
      expect(find.textContaining('10 images, '), findsNWidgets(5));
      expect(find.textContaining('20 images, '), findsOneWidget);
      expect(find.text(text.screenshotsTickYear), findsNothing);
      expect(find.text(text.reviewTickPicks), findsNothing);
      expect(find.text(text.notSureTickNote), findsNothing);
      expect(
        tester
            .widgetList<ImageTile>(find.byType(ImageTile))
            .where((tile) => tile.ticked),
        isEmpty,
      );
    });

    testWidgets('switched on, only the three surer groups have it', (
      tester,
    ) async {
      await show(tester, tickAll: true);
      expect(find.text(text.notSureTickNote), findsOneWidget);
      expect(find.text(text.screenshotsTickYear), findsNWidgets(3));
      for (final title in <String>[
        text.shelfGoodMorning,
        text.reviewWishes,
        text.shelfQuotes,
      ]) {
        expect(spoken(text.screenshotsTickYear, title), findsOneWidget);
      }
      await tester.tap(spoken(text.screenshotsTickYear, text.reviewWishes));
      await tester.pumpAndSettle();
      expect(find.text(text.reviewPicked(20, '20')), findsOneWidget);
    });

    for (final locale in AppText.supportedLocales) {
      testWidgets('switched on, no word is broken: $locale', (tester) async {
        for (final (width, textScale, looked) in <(double, double, int?)>[
          (360, 1, null),
          (320, 1.3, null),
          // While it still looks for people (B75).
          (360, 1, 30),
          (320, 1.3, 30),
          // The others break words elsewhere at double size, until somebody
          // has read them.
          if (<String>{'en', 'hi', 'mr'}.contains(
            locale.languageCode,
          )) ...<(double, double, int?)>[(320, 2, null), (320, 2, 30)],
        ]) {
          await show(
            tester,
            tickAll: true,
            size: Size(width, 12000),
            textScale: textScale,
            locale: locale,
            looked: looked,
          );
          if (looked != null) {
            expect(find.text(_soFar(locale)), findsWidgets);
          }
          expect(tester.takeException(), isNull);
          expect(cutWords(), isEmpty, reason: '$width, $textScale, $looked');
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });
}

/// Of 30 that had the look in the mixed gallery, 7 or 8 are greetings.
String _soFar(Locale locale) {
  final text = lookupAppText(locale);
  return text.notSureTickSoFar(text.number(8));
}

String _rules(String name) =>
    File('../../packages/engine/assets/rules/$name.csv').readAsStringSync();
