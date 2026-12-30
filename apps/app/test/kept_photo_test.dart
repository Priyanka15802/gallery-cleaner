import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/words.dart';
import 'package:app/src/state/one_move.dart';
import 'package:app/src/app.dart';
import 'package:app/src/state/kept_photo.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/widgets/gallery_drawing.dart';
import 'package:app/src/widgets/kept_photo_card.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/memory_phone.dart';
import 'support/move.dart';
import 'support/quiet_phone.dart';
import 'support/visit.dart';

void main() {
  setUpAll(loadFonts);

  late AppText text;
  late MemoryNotes notes;
  late DateTime today;

  setUp(() {
    // Whoever has seen the card about Pro can see a photo.
    notes = MemoryNotes()
      ..write('pro_card_shown', 'yes').ignore()
      // The question for a rating came already. After the third clean it would
      // take the photo's place.
      ..write('rating_asked_times', '2').ignore();
    today = DateTime(2026, 12, 28, 21);
  });

  Finder button(String label) => find.widgetWithText(KitButton, label);
  final card = find.byType(KeptPhotoCard);

  /// Starts the app anew, with the notes of the last time.
  Future<void> open(WidgetTester tester, EngineApi phone) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        key: UniqueKey(),
        engine: phone,
        store: FakeStore(),
        notes: notes,
        locale: const Locale('en'),
        now: () => today,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    // Scrolls only to what is out of sight, so that places can be compared.
    if (target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  /// Moves what is ticked on [shelf] to the bin, which ends on Done.
  Future<void> clean(
    WidgetTester tester, [
    Shelf shelf = Shelf.goodMorning,
  ]) async {
    final navigator = tester.state<NavigatorState>(find.byType(Navigator))
      ..popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    navigator.pushNamed('/review', arguments: shelf).ignore();
    await tester.pumpAndSettle();
    await moveUntilDone(tester, text);
  }

  Future<MemoryPhone> cleaned(WidgetTester tester, [MemoryPhone? own]) async {
    final phone = own ?? MemoryPhone();
    await open(tester, phone);
    await tap(tester, button(text.welcomeButton));
    await clean(tester);
    return phone;
  }

  testWidgets('a photo stands in place of the drawn ones, with both ways out '
      'in sight', (tester) async {
    await cleaned(tester);
    expect(find.text('You kept this one'), findsOneWidget);
    expect(find.text('This week in 2025'), findsOneWidget);
    expect(find.byType(PhotosStayDrawing), findsNothing);
    // Without scrolling.
    expect(button(text.keptNotThis).hitTestable(), findsOneWidget);
    expect(button(text.keptOff).hitTestable(), findsOneWidget);
    expect(
      tester.getRect(button(text.keptOff)).bottom,
      lessThanOrEqualTo(tester.getRect(find.text(text.binEmptyNote)).top),
    );
  });

  testWidgets('it never stands beside the card about Pro', (tester) async {
    notes = MemoryNotes();
    await cleaned(tester);
    expect(
      find.text(text.doneProTitle(text.number(OneMove.free))),
      findsOneWidget,
    );
    expect(card, findsNothing);
    expect(find.byType(PhotosStayDrawing), findsOneWidget);
    // Nobody saw it, so it can come after the next clean.
    await clean(tester, Shelf.copies);
    expect(
      find.text(text.doneProTitle(text.number(OneMove.free))),
      findsNothing,
    );
    expect(card, findsOneWidget);
  });

  testWidgets(
    'it comes once a day, also after a restart, and each photo once',
    (tester) async {
      await cleaned(tester);
      await clean(tester, Shelf.copies);
      expect(card, findsNothing);
      expect(find.byType(PhotosStayDrawing), findsOneWidget);

      var phone = await cleaned(tester);
      expect(card, findsNothing);
      expect(phone.asked, isEmpty);

      today = DateTime(2026, 12, 29, 7);
      phone = await cleaned(tester);
      expect(find.text('This week in 2024'), findsOneWidget);
      expect(phone.asked.single, contains('fake-own-1'));
    },
  );

  testWidgets('"Not this one" shows another at once and never this one again', (
    tester,
  ) async {
    await cleaned(tester);
    final before = tester.getRect(card);
    await tap(tester, button(text.keptNotThis));
    expect(find.text('This week in 2025'), findsNothing);
    expect(find.text('This week in 2024'), findsOneWidget);
    expect(tester.getRect(card), before);

    // Long after the app has forgotten what it showed.
    today = DateTime(2027, 6, 20);
    await cleaned(tester);
    expect(find.text('This week in 2025'), findsOneWidget);
    expect(await notes.read('kept_photo_unwanted'), 'fake-own-1');
    expect((await notes.read('kept_photo_shown'))!.split('\n'), <String>[
      '2027-06-20 fake-own-2',
    ]);
  });

  testWidgets('the photo is gone while the next one is looked for', (
    tester,
  ) async {
    final phone = await cleaned(tester);
    final found = Completer<void>();
    phone.wait = found.future;
    await tap(tester, button(text.keptNotThis));
    expect(
      find.descendant(of: card, matching: find.byType(Image)),
      findsNothing,
    );
    expect(find.text('This week in 2025').hitTestable(), findsNothing);
    // The other way out still works, and the late answer changes nothing.
    await tap(tester, button(text.keptOff));
    found.complete();
    await tester.pumpAndSettle();
    expect(find.text(text.keptOffNow), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('after the last one it says so, and nothing moves', (
    tester,
  ) async {
    await cleaned(tester, MemoryPhone(own: 1));
    final before = tester.getRect(card);
    final share = tester.getRect(button(text.shareOffer));
    await tap(tester, button(text.keptNotThis));
    expect(find.text(text.keptNoMore), findsOneWidget);
    expect(button(text.keptNotThis).hitTestable(), findsNothing);
    expect(tester.getRect(card), before);
    expect(tester.getRect(button(text.shareOffer)), share);
  });

  testWidgets('"Don\'t show my photos here" switches it off with one tap, and '
      'Settings switches it on again', (tester) async {
    await cleaned(tester);
    final before = tester.getRect(card);
    await tap(tester, button(text.keptOff));
    expect(find.text(text.keptOffNow), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.getRect(card), before);

    today = DateTime(2026, 12, 29);
    final phone = await cleaned(tester);
    expect(card, findsNothing);
    expect(phone.asked, isEmpty, reason: 'nothing is looked for either');

    Future<void> flip() async {
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/settings')
          .ignore();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(text.settingsKept),
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }

    await flip();
    final toggle = find.widgetWithText(SwitchListTile, text.settingsKept);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tap(tester, toggle);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await clean(tester, Shelf.copies);
    expect(card, findsOneWidget);
  });

  testWidgets('without a photo Done stays as it is', (tester) async {
    for (final phone in <MemoryPhone>[
      MemoryPhone(own: 0),
      MemoryPhone()..broken = true,
      MemoryPhone(
        unreadable: const <String>{'fake-own-1', 'fake-own-2', 'fake-own-3'},
      ),
    ]) {
      await cleaned(tester, phone);
      expect(phone.asked, isNotEmpty);
      expect(card, findsNothing);
      expect(find.byType(PhotosStayDrawing), findsOneWidget);
    }
  });

  testWidgets('one that the phone cannot open is passed over', (tester) async {
    await cleaned(
      tester,
      MemoryPhone(unreadable: const <String>{'fake-own-1'}),
    );
    expect(find.text('This week in 2024'), findsOneWidget);
  });

  testWidgets('one that the camera did not take is passed over', (
    tester,
  ) async {
    final phone = MemoryPhone(fromChat: const <String>{'fake-own-1'});
    await cleaned(tester, phone);
    expect(find.text('This week in 2024'), findsOneWidget);
    expect(phone.asked.last, contains('fake-own-1'));
  });

  testWidgets('it is looked for as soon as a shelf is opened, not when the '
      'move is confirmed', (tester) async {
    final phone = MemoryPhone();
    await open(tester, phone);
    await tap(tester, button(text.welcomeButton));
    expect(phone.asked, isEmpty);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator))
      ..pushNamed('/review', arguments: Shelf.goodMorning).ignore();
    await tester.pumpAndSettle();
    expect(phone.asked, hasLength(1));

    // Whatever takes this long is there in time while the person looks.
    await tap(tester, moveButton(text));
    await tap(tester, moveButton(text).last);
    expect(navigator.canPop(), isTrue);
    expect(card, findsOneWidget);
    expect(phone.asked, hasLength(1));
  });

  testWidgets('a slow phone has as long as the person looks', (tester) async {
    final found = Completer<void>();
    final phone = MemoryPhone()..wait = found.future;
    await open(tester, phone);
    await tap(tester, button(text.welcomeButton));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    // From shelf to shelf there is one search, not one for each.
    for (final shelf in <Shelf>[Shelf.copies, Shelf.goodMorning]) {
      navigator.popUntil((route) => route.isFirst);
      navigator.pushNamed('/review', arguments: shelf).ignore();
      await tester.pumpAndSettle();
    }
    expect(phone.asked, hasLength(1));
    found.complete();
    await tester.pumpAndSettle();
    await tap(tester, moveButton(text));
    await tap(tester, moveButton(text).last);
    expect(card, findsOneWidget);
  });

  testWidgets('a "no" before the move keeps it', (tester) async {
    final phone = MemoryPhone();
    await open(tester, phone);
    await tap(tester, button(text.welcomeButton));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/review', arguments: Shelf.goodMorning)
        .ignore();
    await tester.pumpAndSettle();
    await tap(tester, moveButton(text));
    await tap(tester, button(text.cancel));
    await tap(tester, moveButton(text));
    await tap(tester, moveButton(text).last);
    expect(card, findsOneWidget);
    expect(phone.asked, hasLength(1));
  });

  test('one that is moved to the bin itself is not shown', () async {
    final photos = KeptPhotoController(MemoryPhone(), notes, () => today);
    addTearDown(photos.dispose);
    await photos.prepare();
    photos.moved(<String>['another']);
    expect(photos.take()?.id, 'fake-own-1');

    await photos.prepare();
    photos.moved(<String>['fake-own-1']);
    expect(photos.take(), isNull);
  });

  test('one that was not found before the move is not shown', () async {
    final found = Completer<void>();
    final phone = MemoryPhone()..wait = found.future;
    final photos = KeptPhotoController(phone, notes, () => today);
    addTearDown(photos.dispose);
    final search = photos.prepare();
    photos.moved(<String>['another']);
    found.complete();
    await search;
    expect(photos.take(), isNull);
  });

  test('a look that nobody waits for any more does not ask again, which '
      'would end the one that counts', () async {
    final first = Completer<void>();
    final phone = MemoryPhone(fromChat: const <String>{'fake-own-1'})
      ..wait = first.future;
    final photos = KeptPhotoController(phone, notes, () => today);
    addTearDown(photos.dispose);
    final old = photos.prepare();
    await pumpEventQueue();
    await photos.choose(on: false);
    await photos.choose(on: true);
    final second = Completer<void>();
    phone.wait = second.future;
    final now = photos.prepare();
    await pumpEventQueue();
    expect(phone.asked, hasLength(2));

    // The first answer is one that is passed over.
    first.complete();
    await old;
    await pumpEventQueue();
    expect(phone.asked, hasLength(2));
    second.complete();
    await now;
    expect(photos.take()?.id, 'fake-own-2');
  });

  testWidgets('a shelf where nothing can be picked looks for none', (
    tester,
  ) async {
    final phone = MemoryPhone();
    await open(tester, phone);
    await tap(tester, button(text.welcomeButton));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/review', arguments: Shelf.protected)
        .ignore();
    await tester.pumpAndSettle();
    expect(phone.asked, isEmpty);
  });

  testWidgets('one that comes late does not push anything away', (
    tester,
  ) async {
    final found = Completer<void>();
    await cleaned(tester, MemoryPhone()..wait = found.future);
    expect(card, findsNothing);
    final share = tester.getRect(button(text.shareOffer));
    found.complete();
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(tester.getRect(button(text.shareOffer)), share);
  });

  testWidgets('an engine without own photos has no switch for them', (
    tester,
  ) async {
    await open(tester, _NoMemory());
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/settings')
        .ignore();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(text.eraseTitle),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(text.settingsKept), findsNothing);
  });
}

/// The real engine before it has `MemoryApi`.
class _NoMemory implements EngineApi {
  final EngineApi _phone = QuietPhone();

  @override
  Future<PhotoAccess> access() => _phone.access();

  @override
  Future<BinState> binState() => _phone.binState();

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}
