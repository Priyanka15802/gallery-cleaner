import 'dart:io';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/done_screen.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'look_phone.dart';
import 'memory_phone.dart';
import 'move.dart';
import 'quiet_phone.dart';
import 'space_phone.dart';
import 'video_phone.dart';
import 'year_phone.dart';

/// Around the whole app, so that a picture can be taken of it.
const Key photographed = Key('photographed');

/// Without these every letter is a box in a test.
Future<void> loadFonts() async {
  final anek = FontLoader('packages/ui_kit/Anek')
    ..addFont(
      rootBundle.load('packages/ui_kit/fonts/Anek-Devanagari-Latin.ttf'),
    );
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  // The phone's own fonts draw Gujarati, Bengali, Tamil and Telugu. A test has
  // none, so it loads Anek's fonts for them from test/fonts.
  final scripts = <FontLoader>[
    for (final name in <String>[
      'AnekGujarati',
      'AnekBangla',
      'AnekTamil',
      'AnekTelugu',
    ])
      FontLoader('packages/ui_kit/$name')
        ..addFont(_fontFile('test/fonts/$name-400.ttf'))
        ..addFont(_fontFile('test/fonts/$name-600.ttf'))
        ..addFont(_fontFile('test/fonts/$name-700.ttf')),
  ];
  await Future.wait(<Future<void>>[
    anek.load(),
    icons.load(),
    for (final loader in scripts) loader.load(),
  ]);
}

Future<ByteData> _fontFile(String path) async =>
    ByteData.sublistView(await File(path).readAsBytes());

/// One way in which a person may hold the app.
class Look {
  const Look({
    required this.locale,
    this.textScale = 1,
    this.size = const Size(360, 740),
    this.brightness = Brightness.light,
  });

  final Locale locale;
  final double textScale;
  final Size size;
  final Brightness brightness;

  @override
  String toString() =>
      '${locale.languageCode}, text ${textScale}x, '
      '${size.width.toInt()} by ${size.height.toInt()}, ${brightness.name}';
}

/// Opens every main screen in turn and calls [onScreen] on each one.
///
/// A new screen belongs here. Then it is checked in every language, at double
/// text size and for screen readers, and gets its pictures.
Future<void> visitScreens(
  WidgetTester tester,
  Look look,
  Future<void> Function(String name) onScreen,
) async {
  final dispatcher = tester.platformDispatcher
    ..textScaleFactorTestValue = look.textScale
    ..platformBrightnessTestValue = look.brightness;
  tester.view
    ..physicalSize = look.size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(dispatcher.clearAllTestValues);
  final text = await AppText.delegate.load(look.locale);

  Future<void> start(
    FakeEngine engine, {
    StoreApi? store,
    ReminderApi? reminders,
    DateTime? day,
    PhoneNotes? notes,
  }) async {
    await tester.pumpWidget(
      RepaintBoundary(
        key: photographed,
        child: GalleryApp(
          key: UniqueKey(),
          engine: engine,
          store: store ?? FakeStore(),
          reminders: reminders ?? FakeReminders(),
          notes: notes,
          locale: look.locale,
          // A day in the year of the pretend gallery.
          now: () => day ?? DateTime(2026, 12, 28),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  PretendGallery gallery({
    PhotoAccess access = PhotoAccess.full,
    Duration tick = Duration.zero,
    int count = 300,
  }) => PretendGallery(count: count, startAccess: access, tick: tick);

  final navigator = find.byType(Navigator);
  Future<void> go(String route, [Object? arguments]) async {
    tester
        .state<NavigatorState>(navigator)
        .pushNamed(route, arguments: arguments)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> back() async {
    tester.state<NavigatorState>(navigator).pop();
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(KitButton, label);

  // The start, and three answers to the phone's question.
  await start(gallery(access: PhotoAccess.notAsked));
  await onScreen('welcome');
  await tapOn(button(text.welcomeButton));
  await onScreen('permission');
  for (final (name, access) in <(String, PhotoAccess)>[
    ('permission_refused', PhotoAccess.denied),
    ('permission_blocked', PhotoAccess.blocked),
    ('permission_some', PhotoAccess.selectedOnly),
  ]) {
    await start(gallery(access: access));
    await go('/permission');
    await onScreen(name);
  }

  // A scan that is still at work, and one that was stopped.
  final working = gallery(tick: const Duration(milliseconds: 100));
  final phoneNotices = FakeReminders();
  await start(working, reminders: phoneNotices);
  await tester.ensureVisible(button(text.welcomeButton));
  await tester.pumpAndSettle();
  await tester.tap(button(text.welcomeButton));
  // Settling would wait for the end of the scan.
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await onScreen('scan_start');
  for (var i = 0; i < 22; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await onScreen('scan');
  for (final (name, rest) in <(String, ScanRest)>[
    ('scan_warm', ScanRest.phoneIsHot),
    ('scan_battery', ScanRest.batteryIsLow),
  ]) {
    working.rest = rest;
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await onScreen(name);
  }
  working.rest = null;
  // "Tell me when it's done", and a phone that shows no notices.
  for (final (name, tap) in <(String, String)>[
    ('scan_notice', text.noticeOffer),
    ('scan_notice_blocked', text.noticeTakeBack),
  ]) {
    await tester.ensureVisible(button(tap));
    await tester.pump();
    await tester.tap(button(tap));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (tap == text.noticeTakeBack) {
      phoneNotices.phoneAllows = false;
      await tester.ensureVisible(button(text.noticeOffer));
      await tester.pump();
      await tester.tap(button(text.noticeOffer));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pump();
    await onScreen(name);
  }
  await tester.ensureVisible(button(text.scanStop));
  await tester.pump();
  await tester.tap(button(text.scanStop));
  await tester.pumpAndSettle();
  await onScreen('scan_stopped');
  await tapOn(button(text.scanContinue));
  for (var i = 0; i < 70; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
  tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .jumpTo(0);
  await tester.pump();
  // Over, with the first images still to clear.
  await onScreen('scan_over');

  // On a phone where a search goes on behind other apps.
  final behind = gallery(tick: const Duration(milliseconds: 100))
    ..behind = true;
  await start(behind);
  await tester.ensureVisible(button(text.welcomeButton));
  await tester.pumpAndSettle();
  await tester.tap(button(text.welcomeButton));
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await onScreen('scan_behind');
  for (var i = 0; i < 70; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
  await go('/how');
  await onScreen('how_behind');
  await back();
  await go('/privacy');
  await onScreen('privacy_behind');

  // The first clean while the search goes on. So slow that settling does not
  // reach its end.
  const slow = Duration(seconds: 5);
  await start(gallery(tick: slow));
  await tapOn(button(text.welcomeButton));
  for (var i = 0; i < 30; i++) {
    await tester.pump(slow);
  }
  await tapOn(button(text.firstSee));
  await tapOn(moveButton(text));
  await tapOn(moveButton(text).last);
  await onScreen('done_early');
  // The rest of the shelf may wait below, still ticked.
  tester
      .state<NavigatorState>(navigator)
      .popUntil((route) => route.settings.name == '/shelves');
  await tester.pumpAndSettle();
  await onScreen('scan_after_first');

  // So few forwards that the first card offers what there is to look at.
  await start(gallery(tick: slow, count: 30));
  await tapOn(button(text.welcomeButton));
  for (var i = 0; i < 13; i++) {
    await tester.pump(slow);
  }
  await tester.pumpAndSettle();
  await onScreen('scan_few');

  // Nothing to show, and things that do not work.
  final quiet = QuietPhone();
  await start(quiet);
  await tapOn(button(text.welcomeButton));
  await onScreen('nothing_found');
  await go('/review', Shelf.goodMorning);
  await onScreen('review_empty');
  await back();
  await go('/bin');
  await onScreen('bin_empty');
  await back();
  quiet.broken = true;
  await go('/bin');
  await onScreen('bin_unknown');
  await start(QuietPhone(startAccess: PhotoAccess.selectedOnly));
  await tapOn(button(text.welcomeButton));
  await onScreen('nothing_in_some');
  await start(QuietPhone(broken: true));
  await tapOn(button(text.welcomeButton));
  await onScreen('scan_failed');

  // From the shelves to the bin.
  await start(gallery());
  await tapOn(button(text.welcomeButton));
  await onScreen('shelves');
  for (final (name, shelf) in <(String, Shelf)>[
    ('review_safe', Shelf.protected),
    ('review_festivals', Shelf.festivals),
    ('review', Shelf.goodMorning),
  ]) {
    if (shelf != Shelf.protected) await back();
    await tapOn(find.widgetWithText(ShelfTile, text.shelf(shelf)));
    await onScreen(name);
  }
  // With large text the words fill a small phone, and the images come after.
  while (find.byType(ImageTile).evaluate().isEmpty) {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.byType(ImageTile).first);
  await tester.pumpAndSettle();
  await tester.longPress(find.byType(ImageTile).first);
  await tester.pumpAndSettle();
  await onScreen('large_view');
  await tapOn(button(text.reviewKeep));
  await onScreen('large_view_kept');
  await tapOn(button(text.swipeUndo));
  await back();
  await tapOn(moveButton(text));
  await onScreen('confirm');
  await tapOn(moveButton(text).last);
  await onScreen('done');
  // "Share a card" stands back for the card about Pro, which shows only once.
  await go('/done', tester.widget<DoneScreen>(find.byType(DoneScreen)).result);
  await tapOn(button(text.shareOffer));
  await onScreen('share_card');
  await back();
  await back();
  await go('/bin');
  await onScreen('bin');
  while (find.byType(ImageTile).evaluate().isEmpty) {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  await tapOn(find.byType(ImageTile).first);
  await onScreen('bin_picked');

  // After the first clean 11 go at a time, on a shelf and on all of them
  // together. Whoever has Pro moves everything with one button.
  await start(gallery());
  await tapOn(button(text.welcomeButton));
  await tapOn(find.widgetWithText(ShelfTile, text.shelf(Shelf.goodMorning)));
  await tapOn(moveButton(text));
  await tapOn(moveButton(text).last);
  await tester.scrollUntilVisible(
    button(text.doneMore),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tapOn(button(text.doneMore));
  await onScreen('review_eleven');
  await go('/everything');
  await onScreen('everything');
  await start(gallery(), store: FakeStore(start: ProStatus.pro));
  await tapOn(button(text.welcomeButton));
  await onScreen('shelves_pro');
  await go('/everything');
  await onScreen('everything_pro');

  // An own photo after a clean, and both ways out. Whoever has Pro sees no
  // card about it.
  for (final (name, way) in <(String, String)>[
    ('done_kept_none', text.keptNotThis),
    ('done_kept_off', text.keptOff),
  ]) {
    await start(MemoryPhone(own: 1), store: FakeStore(start: ProStatus.pro));
    await tapOn(button(text.welcomeButton));
    await tapOn(find.widgetWithText(ShelfTile, text.shelf(Shelf.goodMorning)));
    await tapOn(moveButton(text));
    await tapOn(moveButton(text).last);
    if (way == text.keptNotThis) await onScreen('done_kept');
    await tapOn(button(way));
    await onScreen(name);
  }

  // The third clean, with the question for a rating.
  final notes = MemoryNotes();
  await notes.write('pro_card_shown', 'yes');
  await notes.write('cleans', '2');
  final third = gallery();
  await start(third, notes: notes);
  await tapOn(button(text.welcomeButton));
  final last = await third.findings(Shelf.goodMorning, limit: 20);
  await go(
    '/done',
    await third.moveToBin(<String>[for (final f in last) f.item.id]),
  );
  await onScreen('done_rating');

  // "Take a look", one image at a time.
  await start(gallery());
  await tapOn(button(text.welcomeButton));
  await tapOn(find.widgetWithText(ShelfTile, text.shelfNotSure));
  await onScreen('review_not_sure');
  while (button(text.swipeStart).evaluate().isEmpty) {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  await tapOn(button(text.swipeStart));
  await onScreen('swipe');
  await tapOn(find.byTooltip(text.whyHere));
  await onScreen('swipe_why');
  await back();
  await tapOn(button(text.swipeBin));
  while (button(text.swipeKeep).evaluate().isNotEmpty) {
    await tapOn(button(text.swipeKeep));
  }
  await onScreen('swipe_over');

  // The same shelf with every kind of image, in its groups.
  await start(LookPhone.mixed(40));
  await go('/review', Shelf.notSure);
  await onScreen('review_not_sure_groups');

  // From the end of Festivals, and from Done after it, to those of the same
  // kind there (B83).
  await start(LookPhone.mixed(200));
  await tapOn(button(text.welcomeButton));
  await tapOn(find.widgetWithText(ShelfTile, text.shelfFestivals));
  final line = button(text.moreFestivals('57'));
  Future<void> toTheEnd() async {
    await tester.scrollUntilVisible(
      line,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  await toTheEnd();
  await onScreen('review_more');
  // Whoever looked at it may have scrolled.
  await toTheEnd();
  await tapOn(line);
  await onScreen('review_one_group');
  await back();
  await tapOn(moveButton(text));
  await tapOn(moveButton(text).last);
  await onScreen('done_more_pro');
  await go(
    '/done',
    Moved(
      tester.widget<DoneScreen>(find.byType(DoneScreen)).result,
      from: Shelf.festivals,
    ),
  );
  await onScreen('done_more');

  // On an iPhone the bin shows steps instead of buttons.
  final iPhone = FakeEngine(
    count: 300,
    startAccess: PhotoAccess.full,
    tick: Duration.zero,
    behavesLikeIPhone: true,
  );
  await start(iPhone);
  await tapOn(button(text.welcomeButton));
  final some = await iPhone.findings(Shelf.goodMorning, limit: 20);
  await iPhone.moveToBin(<String>[for (final f in some) f.item.id]);
  await go('/bin');
  await onScreen('bin_iphone');

  // Videos, with a question of their own when they are
  // opened.
  Future<void> openVideos(VideoPhone phone, {StoreApi? store}) async {
    await start(phone, store: store);
    await tapOn(button(text.welcomeButton));
    await tapOn(find.widgetWithText(MoreRow, text.videosTitle));
  }

  await openVideos(VideoPhone());
  await onScreen('videos_ask');
  await openVideos(VideoPhone(videoAnswer: PhotoAccess.denied));
  await tapOn(button(text.permissionButton));
  await onScreen('videos_refused');
  await openVideos(VideoPhone(videoState: PhotoAccess.blocked));
  await onScreen('videos_blocked');
  await openVideos(VideoPhone(videoState: PhotoAccess.selectedOnly));
  await onScreen('videos_some');
  await openVideos(
    VideoPhone(videoState: PhotoAccess.full),
    store: FakeStore(start: ProStatus.pro),
  );
  await onScreen('videos');
  final greetings = find.widgetWithText(MoreRow, text.videosGreetings);
  await tester.scrollUntilVisible(
    greetings,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tapOn(greetings);
  await onScreen('videos_greetings');
  tester.state<NavigatorState>(find.byType(Navigator)).pop();
  await tester.pumpAndSettle();
  await tapOn(moveButton(text));
  await onScreen('videos_confirm');
  await tapOn(moveButton(text).last);
  await onScreen('videos_done');

  // Screenshots, posters and news by year, with one year ticked, and one
  // large.
  for (final (name, title) in <(String, String)>[
    ('screenshots', text.screenshotsTitle),
    ('posters', text.postersTitle),
    ('news', text.newsTitle),
  ]) {
    await start(gallery());
    await tapOn(button(text.welcomeButton));
    await tapOn(find.widgetWithText(MoreRow, title));
    await onScreen(name);
    while (button(text.screenshotsTickYear).evaluate().isEmpty) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    await tapOn(button(text.screenshotsTickYear).first);
    // Back up, where the page says its name.
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    await onScreen('${name}_year');
    while (find.byType(ImageTile).evaluate().isEmpty) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await onScreen('${name}_large');
  }

  // The person's own photos: a group with its others ticked, a year of blurred
  // ones ticked, and one of each large (B78).
  for (final (name, title, all) in <(String, String, String)>[
    ('alike', text.alikeTitle, text.alikeTickOthers),
    ('blurred', text.blurredTitle, text.screenshotsTickYear),
  ]) {
    await start(gallery());
    await tapOn(button(text.welcomeButton));
    await tapOn(find.widgetWithText(MoreRow, title));
    await onScreen(name);
    while (button(all).evaluate().isEmpty) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    await tapOn(button(all).first);
    await onScreen('${name}_ticked');
    while (find.byType(ImageTile).evaluate().isEmpty) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await onScreen('${name}_large');
  }

  // Where the space is, from the first card or the list under the shelves.
  await start(SpacePhone());
  await go('/space');
  await onScreen('space');
  final spaced = SpacePhone();
  await start(spaced);
  await tapOn(button(text.welcomeButton));
  final moved = await spaced.findings(Shelf.goodMorning, limit: 20);
  await spaced.moveToBin(<String>[for (final f in moved) f.item.id]);
  final spaceLine = find.widgetWithText(MoreRow, text.spaceTitle);
  await tapOn(spaceLine);
  await onScreen('space_bin');
  await back();
  await tester.ensureVisible(spaceLine);
  await tester.pumpAndSettle();
  await onScreen('space_line_bin');

  // Back a day later: how many are new on each shelf.
  final before = MemoryNotes();
  await before.write('visits', '2026-12-22T19:00:00');
  await start(gallery(), notes: before);
  await onScreen('welcome_back');
  await tapOn(button(text.welcomeButton));
  await onScreen('shelves_news');

  // The most repeated first.
  await start(gallery());
  await tapOn(button(text.welcomeButton));
  await tapOn(find.widgetWithText(ShelfTile, text.shelfCopies));
  await onScreen('review_copies');

  // The year in numbers, and the picture of it. Then a year "so far" in which
  // other kinds came more often than good mornings.
  final yearLine = find.widgetWithText(MoreRow, text.yearTitle('2026'));
  await start(YearPhone());
  await tapOn(button(text.welcomeButton));
  await tester.ensureVisible(yearLine);
  await tester.pumpAndSettle();
  await onScreen('year_line');
  await tapOn(yearLine);
  await onScreen('year');
  await tapOn(button(text.shareNow));
  await onScreen('year_card');
  await start(YearPhone(YearPhone.festive), day: DateTime(2027, 8, 3));
  await tapOn(button(text.welcomeButton));
  await tapOn(find.widgetWithText(MoreRow, text.yearTitleSoFar('2027')));
  await onScreen('year_so_far');
  await tapOn(button(text.shareNow));
  await onScreen('year_card_so_far');

  // Pro, before and after buying, and without a store.
  await start(gallery());
  await go('/pro');
  await onScreen('pro');
  await start(gallery(), store: FakeStore(start: ProStatus.pro));
  await go('/pro');
  await onScreen('pro_owned');

  // Settings, how it works, and the question before erasing.
  await start(gallery());
  await go('/how');
  await onScreen('how');
  await back();
  await go('/privacy');
  // An empty page would pass every check.
  expect(find.byType(ListView), findsOneWidget);
  await onScreen('privacy');
  await back();
  await go('/settings');
  await onScreen('settings');
  await tester.scrollUntilVisible(
    find.text(text.eraseTitle),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tapOn(find.text(text.eraseTitle));
  await onScreen('erase');

  // Reminders for someone with Pro: on, and blocked by the phone.
  final reminders = FakeReminders();
  await start(
    gallery(),
    store: FakeStore(start: ProStatus.pro),
    reminders: reminders,
  );
  await go('/settings');
  Future<void> flip() async {
    final list = find.byType(Scrollable).last;
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pump();
    final title = find.text(text.remindersTitle);
    await tester.scrollUntilVisible(title, 200, scrollable: list);
    await tapOn(title);
  }

  await flip();
  await onScreen('settings_reminders');
  await flip();
  reminders.phoneAllows = false;
  await flip();
  await onScreen('settings_reminders_blocked');

  // The guide for WhatsApp differs between the phones.
  await go('/source');
  await onScreen('source');
  await back();
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  try {
    await go('/source');
    await onScreen('source_iphone');
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}
