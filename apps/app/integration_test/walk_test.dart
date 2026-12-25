import 'dart:io';

import 'package:app/l10n/app_text.dart';
import 'package:app/main.dart' as app;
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
/// ENGINE=real and answers the phone's own questions. It deletes images.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('from Welcome to an empty bin', (tester) async {
    final text = await AppText.delegate.load(const Locale('en'));
    final walk = _Walk(tester, text);
    _answerWith(yes: true);
    app.main();
    await walk.press(text.welcomeButton);
    await walk.press(text.permissionButton);

    final clock = Stopwatch()..start();
    final shelf = find.widgetWithText(
      ShelfTile,
      text.shelf(Shelf.goodMorning),
      skipOffstage: false,
    );
    await walk.see(shelf, within: const Duration(minutes: 15));
    _say('good-morning shelf after ${clock.elapsed.inSeconds} s');
    // The app hides it when the phone does not answer, so ask once here.
    await ScreenOn.phone.invokeMethod<void>('keepOn', true);
    await walk.see(
      find.text(text.scanNothingMoves),
      within: const Duration(minutes: 15),
      every: const Duration(seconds: 1),
    );
    _say('scan done after ${clock.elapsed.inSeconds} s');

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

    // "No" in the phone's own box moves nothing.
    await walk.press(text.shelf(Shelf.goodMorning));
    await walk.see(find.text(first.picked));
    _answerWith(yes: false);
    await walk.move();
    await walk.see(find.text(text.moveCancelled));
    expect((await engine.binState()).count, 0);
    expect(find.text(first.picked), findsOneWidget);

    // "Yes" moves all of them, and nothing is called free yet.
    _answerWith(yes: true);
    await walk.move();
    await walk.see(find.text(first.inBin));
    expect(find.text(text.binFreed(first.size)), findsNothing);
    expect((await engine.binState()).count, first.ids.length);
    expect(await _shown(engine), isNot(contains(isIn(first.ids))));

    // Everything comes back.
    await walk.press(text.backToShelves);
    await walk.press(text.binTitle);
    await walk.press(text.binRestoreAll);
    await walk.see(find.text(text.binNothing));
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
    await walk.press(text.binEmptyNow);
    await walk.see(find.text(text.binFreed(second.size)));
    expect((await engine.binState()).count, 0);
    expect(await engine.thumbnail(second.ids.first), isNull);
    expect(await _shown(engine), isNot(contains(isIn(second.ids))));
  }, timeout: const Timeout(Duration(minutes: 40)));
}

/// Uses the app as a person does. A real phone takes its time, so each step
/// waits until its button is there and can be pressed.
class _Walk {
  _Walk(this.tester, this.text);

  final WidgetTester tester;
  final AppText text;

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

  /// The button at the bottom, then the same one in our own question.
  Future<void> move() async {
    await press(text.reviewMove);
    await see(find.text(text.cancel).hitTestable());
    await press(text.reviewMove);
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
