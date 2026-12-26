import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/ear.dart';
import 'support/visit.dart';

/// Writes down what the phone is asked and told, and can fail.
class ToldNotices extends FakeReminders {
  final List<({String channel, String title, String body, String none})> told =
      <({String channel, String title, String body, String none})>[];
  int takenBack = 0;
  bool broken = false;

  @override
  Future<ReminderStatus> tellWhenDone({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithNone,
  }) {
    if (broken) throw Exception('no');
    told.add((
      channel: channelName,
      title: title,
      body: body,
      none: bodyWithNone,
    ));
    return super.tellWhenDone(
      channelName: channelName,
      title: title,
      body: body,
      bodyWithNone: bodyWithNone,
    );
  }

  @override
  Future<void> dontTell() {
    if (broken) throw Exception('no');
    takenBack++;
    return super.dontTell();
  }
}

/// An engine's reminders that cannot tell when a search is done.
class OnlyFestivals implements ReminderApi {
  @override
  Future<ReminderStatus> status() async => ReminderStatus.off;

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

class CountedGallery extends PretendGallery {
  CountedGallery()
    : super(count: 300, tick: tick, startAccess: PhotoAccess.full);

  int opened = 0;

  @override
  Future<void> openSystemSettings() async => opened++;
}

/// So slow that settling does not reach the end of the search.
const Duration tick = Duration(seconds: 5);

void main() {
  setUpAll(loadFonts);

  late AppText text;
  late CountedGallery phone;

  Finder button(String label) => find.widgetWithText(KitButton, label);

  Future<void> search(
    WidgetTester tester,
    ReminderApi? notices, {
    Locale locale = const Locale('en'),
    double textScale = 1,
    ProStatus pro = ProStatus.free,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    text = await AppText.delegate.load(locale);
    phone = CountedGallery();
    await tester.pumpWidget(
      GalleryApp(
        engine: phone,
        store: FakeStore(start: pro),
        reminders: notices,
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(button(text.welcomeButton));
    await tester.pumpAndSettle();
    await tester.tap(button(text.welcomeButton));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(button(label));
    await tester.pumpAndSettle();
    await tester.tap(button(label));
    await tester.pumpAndSettle();
  }

  Future<void> wait(WidgetTester tester, int ticks) async {
    for (var i = 0; i < ticks; i++) {
      await tester.pump(tick);
    }
    await tester.pumpAndSettle();
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(tick);
  }

  void comeBack(WidgetTester tester) {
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
  }

  testWidgets(
    'nobody is asked before the tap, and a second tap takes it back',
    (tester) async {
      final notices = ToldNotices();
      await search(tester, notices);
      await wait(tester, 10);
      comeBack(tester);
      await wait(tester, 2);
      expect(notices.told, isEmpty);

      await tap(tester, text.noticeOffer);
      expect(notices.told, hasLength(1));
      expect(find.text(text.noticeOn), findsOneWidget);
      expect(find.text(text.scanStill), findsNothing);

      await tap(tester, text.noticeTakeBack);
      expect(notices.takenBack, 1);
      expect(await notices.searchNotice(), ReminderStatus.off);
      expect(find.text(text.scanStill), findsOneWidget);
      expect(button(text.noticeOffer), findsOneWidget);
      expect(notices.told, hasLength(1));
      await end(tester);
    },
  );

  testWidgets('goes away with the search', (tester) async {
    await search(tester, ToldNotices());
    await tap(tester, text.noticeOffer);
    await wait(tester, 80);
    expect(button(text.scanStop), findsNothing);
    expect(find.text(text.noticeOn), findsNothing);
    expect(button(text.noticeTakeBack), findsNothing);
  });

  testWidgets('leads to the settings when the phone shows no notices', (
    tester,
  ) async {
    final notices = ToldNotices()..phoneAllows = false;
    await search(tester, notices);
    await tap(tester, text.noticeOffer);
    expect(find.text(text.noticeBlocked), findsOneWidget);
    await tap(tester, text.noticeAllow);
    expect(phone.opened, 1);
    expect(notices.told, hasLength(1));

    // Allowed there, then back in the app.
    notices.phoneAllows = true;
    comeBack(tester);
    await tester.pumpAndSettle();
    expect(find.text(text.noticeBlocked), findsNothing);
    expect(find.text(text.noticeOn), findsOneWidget);
    expect(notices.told, hasLength(1));
    await end(tester);
  });

  testWidgets('says so when it did not work, and can be tried again', (
    tester,
  ) async {
    final notices = ToldNotices()..broken = true;
    await search(tester, notices);
    await tap(tester, text.noticeOffer);
    expect(find.text(text.remindersFailed), findsOneWidget);
    expect(button(text.noticeOffer), findsOneWidget);
    notices.broken = false;
    await tap(tester, text.noticeOffer);
    expect(find.text(text.noticeOn), findsOneWidget);
    await end(tester);
  });

  testWidgets('is on Done too while the search goes on, and says the same', (
    tester,
  ) async {
    await search(tester, ToldNotices());
    await wait(tester, 30);
    await tap(tester, text.firstSee);
    await tap(tester, text.reviewMove);
    await tester.tap(button(text.reviewMove).last);
    await tester.pumpAndSettle();
    expect(find.text(text.doneTitle), findsOneWidget);
    await tester.ensureVisible(button(text.noticeOffer));
    await tester.pumpAndSettle();
    final at = tester.getTopLeft(button(text.noticeOffer));
    await tester.tap(button(text.noticeOffer));
    await tester.pumpAndSettle();
    expect(find.textContaining(text.noticeOn), findsOneWidget);
    expect(tester.getTopLeft(button(text.noticeTakeBack)), at);
    await tap(tester, text.backToShelves);
    expect(find.text(text.noticeOn), findsOneWidget);
    expect(button(text.noticeTakeBack), findsOneWidget);
    await end(tester);
  });

  for (final reminders in <ReminderApi?>[null, OnlyFestivals()]) {
    testWidgets('is not offered by a build that has none: $reminders', (
      tester,
    ) async {
      await search(tester, reminders);
      expect(button(text.noticeOffer), findsNothing);
      expect(button(text.scanStop), findsOneWidget);
      await end(tester);
    });
  }

  testWidgets('the phone learns the new words with a new language, and only '
      'when a notice waits', (tester) async {
    final notices = ToldNotices();
    await search(tester, notices);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final hindi = await AppText.delegate.load(const Locale('hi'));
    Future<void> choose(String language) async {
      navigator.pushNamed('/settings').ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.text(language));
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pumpAndSettle();
    }

    await choose('हिन्दी');
    expect(notices.told, isEmpty);
    await tap(tester, hindi.noticeOffer);
    await choose('English');
    expect(notices.told.map((t) => t.title), <String>[
      hindi.noticeTitle,
      text.noticeTitle,
    ]);
    await end(tester);
  });

  testWidgets("ends when the app's data is erased", (tester) async {
    final notices = ToldNotices();
    await search(tester, notices);
    await tap(tester, text.noticeOffer);
    tester.view.physicalSize = const Size(360, 3000);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/settings')
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.eraseTitle));
    await tester.pumpAndSettle();
    await tester.tap(button(text.eraseNow));
    await wait(tester, 2);
    expect(find.text(text.eraseDone), findsOneWidget);
    expect(await notices.searchNotice(), ReminderStatus.off);
    await end(tester);
  });

  testWidgets('a screen reader hears the answer to the tap', (tester) async {
    final spoken = tester.ensureSemantics();
    List<String> live() => <String>[
      for (final stop in stops(tester))
        if (stop.isLive) stop.words,
    ];
    await search(tester, ToldNotices());
    expect(live(), isEmpty);
    await tap(tester, text.noticeOffer);
    expect(live(), <String>[text.noticeOn]);
    await tap(tester, text.noticeTakeBack);
    expect(live(), isEmpty);
    await end(tester);
    spoken.dispose();
  });

  for (final locale in AppText.supportedLocales) {
    for (final scale in <double>[1, 2]) {
      testWidgets('nothing moves with the tap: ${locale.languageCode}, '
          '${scale}x', (tester) async {
        final notices = ToldNotices();
        await search(tester, notices, locale: locale, textScale: scale);
        await wait(tester, 20);
        double below() => tester.getTopLeft(find.byType(ShelfTile).first).dy;
        Future<void> press(String label) async {
          final before = below();
          tester.widget<KitButton>(button(label)).onPressed!();
          await tester.pumpAndSettle();
          expect(below(), before, reason: label);
        }

        await press(text.noticeOffer);
        await press(text.noticeTakeBack);
        notices.phoneAllows = false;
        await press(text.noticeOffer);
        expect(button(text.noticeAllow), findsOneWidget);
        await end(tester);
      });
    }
  }

  test(
    'the words are right for none, one and many in every language',
    () async {
      for (final locale in AppText.supportedLocales) {
        final words = await AppText.delegate.load(locale);
        final body = words.noticeBody('{count}');
        // The phone puts the number in later and cannot choose between "image"
        // and "images", so the number stands alone after a colon.
        expect(
          body,
          matches(RegExp(r'^[^{}0-9]+: \{count\}[.।] [^{}0-9]+$')),
          reason: '$locale',
        );
        expect(words.noticeBodyNone, isNot(contains('{')), reason: '$locale');
        // How it works calls the button by its name.
        expect(words.howNotice, contains('“${words.noticeOffer}”'));
        if (locale.languageCode case 'en' || 'hi' || 'mr') {
          final policy = await rootBundle.loadString(
            'assets/privacy/${locale.languageCode}.txt',
          );
          expect(policy, contains('“${words.noticeOffer}”'), reason: '$locale');
        }
      }
    },
  );
}
