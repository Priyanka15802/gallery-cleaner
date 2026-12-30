import 'dart:io';

import 'package:app/l10n/app_text.dart';
import 'package:app/main.dart' as app;
import 'package:app/src/app_scope.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/state/app_settings.dart';
import 'package:app/src/state/one_move.dart';
import 'package:app/src/state/year_back.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/widgets/kept_photo_card.dart';
import 'package:app/src/widgets/screen_on.dart';
import 'package:app/src/widgets/thumbnail.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// The whole app on the real engine and a part of the drawn test gallery, by its buttons
/// only. `tool/walk_on_emulator.sh` loads the gallery, builds the app with
/// ENGINE=real, answers the phone's own questions and takes the pictures. It deletes
/// images.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const bool.fromEnvironment('NO_FORWARDS') ? _noForwards() : _wholeWay();
}

/// On a phone that has only its owner's own photos.
void _noForwards() {
  testWidgets('a gallery without forwards', (tester) async {
    final text = await AppText.delegate.load(const Locale('en'));
    final walk = _Walk(tester, text, prefix: 'none-');
    _answerWith(yes: true);
    app.main();
    await walk.press(text.welcomeButton);
    await walk.press(text.permissionButton);
    await walk.see(
      find.text(text.nothingFound),
      within: const Duration(minutes: 10),
    );
    await walk.picture('nothing-found');
    await walk.scrollDown();
    await walk.picture('nothing-found-further-down');
    // What is there was guarded or left alone, so nothing at all is ticked.
    for (final shelf in Shelf.values) {
      final items = await RealEngine().findings(shelf, limit: 1000);
      expect(items.where((f) => f.tickedInAdvance), isEmpty);
    }
    await walk.press(text.binTitle);
    await walk.see(find.text(text.binNothing));
    await walk.picture('bin');
  }, timeout: const Timeout(Duration(minutes: 15)));
}

void _wholeWay() {
  testWidgets('from Welcome to an empty bin', (tester) async {
    final text = await AppText.delegate.load(const Locale('en'));
    final walk = _Walk(tester, text);
    _answerWith(yes: true);
    app.main();
    await walk.see(find.text(text.welcomeButton));
    await walk.picture('welcome');
    await walk.press(text.welcomeButton);
    await walk.see(find.text(text.permissionButton));
    await walk.picture('before-the-question');
    await walk.press(text.permissionButton);
    await walk.see(find.text(text.noticeOffer));
    await walk.picture('search-begins');
    // From Android 13 on, the phone asks whether it may show notices.
    await walk.press(text.noticeOffer);
    await walk.see(find.text(text.noticeTakeBack));
    await walk.picture('tell-me-when-done');

    final clock = Stopwatch()..start();
    final shelf = find.widgetWithText(
      ShelfTile,
      text.shelf(Shelf.goodMorning),
      skipOffstage: false,
    );
    await walk.see(shelf, within: const Duration(minutes: 15));
    _say('good-morning shelf after ${clock.elapsed.inSeconds} s');
    await walk.picture('first-card');
    // The app hides it when the phone does not answer, so ask once here.
    await ScreenOn.phone.invokeMethod<void>('keepOn', true);
    await walk.see(
      find.text(text.scanNothingMoves),
      within: const Duration(minutes: 20),
      every: const Duration(seconds: 1),
    );
    _say('scan done after ${clock.elapsed.inSeconds} s');
    await walk.picture('search-done');

    // A second look at the same notes, to compare the screen with.
    final engine = RealEngine();
    for (final kept in <Shelf>[
      Shelf.devotional,
      Shelf.notSure,
      Shelf.protected,
    ]) {
      final items = await engine.findings(kept, limit: 1000);
      expect(items, isNotEmpty, reason: 'on ${kept.name}');
      expect(items.where((f) => f.tickedInAdvance), isEmpty);
    }
    final first = await _Picks.of(engine, text);
    _say('${first.ids.length} good-morning images are ticked, ${first.size}');
    expect(first.ids.length, greaterThan(5));

    await walk.lookAround(engine);

    // "No" in the phone's own box moves nothing.
    await walk.press(text.shelf(Shelf.goodMorning));
    await walk.see(find.text(first.picked));
    await walk.picture('good-morning');
    _answerWith(yes: false);
    await walk.move(picture: 'move-question');
    await walk.see(find.text(text.moveCancelled));
    await walk.picture('said-no');
    expect((await engine.binState()).count, 0);
    expect(find.text(first.picked), findsOneWidget);

    // "Yes" moves all of them, and nothing is called free yet. The first clean takes
    // up to 51, and Done says how it goes on: 11 at a time, with the phone's own
    // question each time and none of ours.
    _answerWith(yes: true);
    await walk.move();
    if (first.ids.length > OneMove.first) {
      await walk.see(find.text(text.doneMore));
      await walk.picture('done-and-more');
      expect((await engine.binState()).count, OneMove.first);
      await walk.press(text.doneMore);
      for (
        var left = first.ids.length - OneMove.first;
        left > 0;
        left -= OneMove.free
      ) {
        await walk.see(find.text(text.reviewPicked(left, text.number(left))));
        if (left == first.ids.length - OneMove.first) {
          await walk.picture('eleven-at-a-time');
        }
        _answerWith(yes: true);
        await walk.press(_moveLabel(text, left, limit: OneMove.free));
      }
      await walk.see(find.text(text.doneTitle));
      expect(find.text(text.doneMore), findsNothing);
    } else {
      await walk.see(find.text(first.inBin));
    }
    await walk.picture('done');
    // One of the person's own photos, if the phone found it while the shelf was
    // open. Nobody can buy Pro here, so its card does not take the place.
    final kept = find.byType(KeptPhotoCard).evaluate().isNotEmpty;
    _say('an own photo on Done: ${kept ? 'yes' : 'no'}');
    await walk.scrollDown();
    await walk.picture('done-further-down');
    expect(find.text(text.binFreed(first.size)), findsNothing);
    expect((await engine.binState()).count, first.ids.length);
    expect(await _shown(engine), isNot(contains(isIn(first.ids))));

    // Everything comes back.
    await walk.press(text.backToShelves);
    await walk.see(find.text(text.binTitle));
    await walk.picture('shelves-after');
    await walk.press(text.binTitle);
    await walk.see(find.text(text.binRestoreAll));
    await walk.picture('bin');
    await walk.press(text.binRestoreAll);
    await walk.see(find.text(text.binNothing));
    await walk.picture('bin-all-back');
    expect((await engine.binState()).count, 0);
    expect(await _shown(engine), containsAll(first.ids));

    // What came back is the person's choice, so none of it is ticked for them.
    // Others can be ticked now: copies whose best one was away for a moment
    // are on this shelf until the next scan puts the group together again.
    final others = await _Picks.of(engine, text);
    _say('${others.ids.length} others are ticked after bringing all back');
    expect(others.ids, isNot(contains(isIn(first.ids))));
    await tester.pageBack();
    await walk.press(text.shelf(Shelf.goodMorning));
    await walk.see(find.text(others.picked));

    // The person's own tap still ticks one, and this time the bin is emptied.
    final second = others.and(await walk.tick(first));
    await walk.see(find.text(second.picked));
    await walk.move();
    await walk.see(find.text(second.inBin));
    // Once a day at most.
    if (kept) expect(find.byType(KeptPhotoCard), findsNothing);
    final asked = Stopwatch()..start();
    final own = await engine.ownPhoto(DateTime.now());
    _say(
      'asked for an own photo again: ${own == null ? 'none' : 'one'} '
      'after ${asked.elapsedMilliseconds} ms',
    );
    await walk.picture('done-again');
    await walk.scrollDown();
    await walk.picture('done-again-further-down');
    await walk.press(text.binEmptyNow);
    await walk.see(find.text(text.binFreed(second.size)));
    await walk.picture('emptied');
    expect((await engine.binState()).count, 0);
    expect(await engine.thumbnail(second.ids.first), isNull);
    expect(await _shown(engine), isNot(contains(isIn(second.ids))));
  }, timeout: const Timeout(Duration(minutes: 40)));
}

/// Uses the app as a person does. A real phone takes its time, so each step
/// waits until its button is there and can be pressed.
class _Walk {
  _Walk(this.tester, this.text, {this.prefix = ''});

  final WidgetTester tester;
  final AppText text;

  /// Of the names of its pictures.
  final String prefix;

  Future<void> see(
    Finder finder, {
    Duration within = const Duration(minutes: 1),
    Duration every = const Duration(milliseconds: 200),
  }) async {
    final clock = Stopwatch()..start();
    while (finder.evaluate().isEmpty) {
      if (clock.elapsed > within) {
        final words = find
            .byType(Text)
            .evaluate()
            .map((e) => (e.widget as Text).data);
        fail('Not seen: $finder. On the screen: ${words.join(' | ')}');
      }
      await tester.pump(every);
    }
  }

  Future<void> press(String label) async {
    await see(find.text(label));
    // The screen may still be sliding in.
    await tester.pump(const Duration(milliseconds: 500));
    final button = find.text(label).hitTestable();
    if (button.evaluate().isEmpty) {
      // Further down than the screen shows, or a question is still closing.
      await tester.ensureVisible(find.text(label).last);
      await see(button);
    }
    await tester.tap(button.first);
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// The button at the bottom, then the one in our own question.
  Future<void> move({String? picture}) async {
    // "Move 51 of 77" while more are ticked than go in one move.
    final button = find.descendant(
      of: find.byType(KitButton),
      matching: find.byWidgetPredicate(
        (w) => w is Text && _isMove(text, w.data ?? ''),
      ),
    );
    await see(button.hitTestable());
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(button.hitTestable().first);
    await tester.pump(const Duration(milliseconds: 500));
    await see(find.text(text.cancel).hitTestable());
    if (picture != null) await this.picture(picture);
    await press(text.reviewMove);
  }

  int _count = 0;

  /// The whole screen as the phone shows it, once everything has arrived.
  Future<void> picture(String name) async {
    await rest();
    _count++;
    await _ask('picture $prefix${'$_count'.padLeft(2, '0')}-$name');
  }

  /// `tool/walk_on_emulator.sh` reads it, does it and takes the file away.
  Future<void> _ask(String what) async {
    final file = File('${Directory.systemTemp.path}/wish')
      ..writeAsStringSync('$what\n');
    final clock = Stopwatch()..start();
    while (file.existsSync()) {
      if (clock.elapsed > const Duration(minutes: 1)) {
        fail('Nobody did this: $what');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Until what slides has arrived and the images are there.
  Future<void> rest() async {
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> scrollDown([double by = 1000]) async {
    // Not at the edge, where the phone would go back instead.
    final middle = tester.getCenter(find.byType(MaterialApp));
    for (var left = by; left > 0; left -= 200) {
      await tester.dragFrom(middle, const Offset(0, -200));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  BuildContext get _onTop => tester.element(find.byType(Scaffold).last);

  /// Every other screen: once by its own row, and then in the dark, with the
  /// largest text and in the other languages.
  Future<void> lookAround(RealEngine engine) async {
    await scrollDown();
    await picture('shelves-further-down');
    final year = await readYearBack(engine, DateTime.now());
    final summary = await engine.screenshotSummary();
    _say('the year: ${year?.numbers.total}, screenshots: ${summary.count}');
    for (final (title, name) in <(String, String)>[
      (text.spaceTitle, 'space'),
      if (summary.count > 0) (text.screenshotsTitle, 'screenshots'),
      if (year != null) (text.yearTitleOf(year), 'year'),
      (text.videosTitle, 'videos'),
    ]) {
      final row = find.widgetWithText(MoreRow, title);
      await see(row);
      await tester.ensureVisible(row);
      await rest();
      await tester.tap(row);
      await picture(name);
      if (name == 'videos') {
        // It explains first, and then the phone asks.
        final allow = find.text(text.permissionButton);
        if (allow.evaluate().isNotEmpty) {
          await press(text.permissionButton);
          await picture('videos-allowed');
        }
      }
      if (name == 'year') {
        await scrollDown();
        await picture('year-further-down');
      }
      await tester.pageBack();
      await rest();
    }

    await _tour('plain', engine, year);
    await _ask('look dark');
    await _tour('dark', engine, year);
    await _ask('look light');
    final settings = AppScope.of(_onTop).settings;
    settings.textSize = TextSize.largest;
    await _tour('large', engine, year);
    settings.textSize = TextSize.phone;
    for (final code in languages.keys.skip(1)) {
      settings.locale = Locale(code);
      await _tour(code, engine, year);
    }
    settings.locale = const Locale('en');
    await rest();
  }

  Future<void> _tour(String look, RealEngine engine, YearBack? year) async {
    await rest();
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(0);
    await picture('$look-shelves');
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await picture('$look-shelves-further-down');
    for (final (route, given, name) in <(String, Object?, String)>[
      (Routes.review, Shelf.goodMorning, 'good-morning'),
      (Routes.review, Shelf.copies, 'copies'),
      (Routes.review, Shelf.festivals, 'festivals'),
      (Routes.review, Shelf.notSure, 'take-a-look'),
      (Routes.review, Shelf.protected, 'kept-safe'),
      (Routes.screenshots, null, 'screenshots'),
      (Routes.space, null, 'space'),
      if (year != null) (Routes.year, year, 'year'),
      (Routes.bin, null, 'bin'),
      (Routes.everything, null, 'all-shelves'),
      (Routes.pro, null, 'pro'),
      (Routes.settings, null, 'settings'),
      (Routes.source, null, 'at-the-source'),
      (Routes.how, null, 'how-it-works'),
      (Routes.privacy, null, 'privacy'),
    ]) {
      final navigator = Navigator.of(_onTop);
      navigator.pushNamed(route, arguments: given).ignore();
      await picture('$look-$name');
      if (route == Routes.settings) {
        await scrollDown(600);
        await picture('$look-settings-middle');
        await scrollDown(1600);
        await picture('$look-settings-end');
      }
      if (name == 'good-morning') {
        await tester.longPress(find.byType(Thumbnail).hitTestable().first);
        await picture('$look-one-image');
        navigator.pop();
        await rest();
      }
      navigator.pop();
      await rest();
    }
  }

  /// Taps the first image on the screen that is one of [picks], and says which.
  Future<Finding> tick(_Picks picks) async {
    final byId = <String, Finding>{for (final f in picks._ticked) f.item.id: f};
    final tile = find
        .ancestor(
          of: find.byWidgetPredicate(
            (w) => w is Thumbnail && byId.containsKey(w.id),
          ),
          matching: find.byType(ImageTile),
        )
        .hitTestable();
    await see(tile);
    // The screen may still be sliding in.
    await tester.pump(const Duration(milliseconds: 500));
    final image = find.descendant(
      of: tile.first,
      matching: find.byType(Thumbnail),
    );
    final id = tester.widget<Thumbnail>(image).id;
    await tester.tap(tile.first);
    await tester.pump(const Duration(milliseconds: 500));
    return byId[id]!;
  }
}

/// What is ticked on the good-morning shelf, and how the app says so.
class _Picks {
  _Picks._(this._ticked, this.text);

  final List<Finding> _ticked;
  final AppText text;

  List<String> get ids => <String>[for (final f in _ticked) f.item.id];
  String get size => text.size(_ticked.fold(0, (sum, f) => sum + f.item.bytes));

  static Future<_Picks> of(RealEngine engine, AppText text) async {
    return _Picks._(<Finding>[
      for (final f in await engine.findings(Shelf.goodMorning, limit: 1000))
        if (f.tickedInAdvance) f,
    ], text);
  }

  _Picks and(Finding finding) => _Picks._(<Finding>[..._ticked, finding], text);

  String get picked => text.reviewPicked(ids.length, text.number(ids.length));
  String get inBin => text.binHolds(ids.length, text.number(ids.length), size);
}

String _moveLabel(AppText text, int ticked, {required int limit}) =>
    ticked > limit
    ? text.moveSome(text.number(limit), text.number(ticked))
    : text.reviewMove;

bool _isMove(AppText text, String label) =>
    label == text.reviewMove ||
    RegExp(RegExp.escape(text.moveSome('#', '#')).replaceAll('#', r'[\d,]+'))
        .hasMatch(label);

Future<Set<String>> _shown(RealEngine engine) async => <String>{
  for (final shelf in Shelf.values)
    for (final finding in await engine.findings(shelf, limit: 1000))
      finding.item.id,
};

/// What to press when the phone asks its next question.
/// `tool/walk_on_emulator.sh` reads it from the app's own folder.
void _answerWith({required bool yes}) =>
    File('${Directory.systemTemp.path}/answer')
        .writeAsStringSync(yes ? 'yes' : 'no');

// ignore: avoid_print
void _say(String words) => print('WALK $words');
