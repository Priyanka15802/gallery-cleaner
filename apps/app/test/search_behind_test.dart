import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/visit.dart';

/// Writes down in which order the phone is told things.
class ToldPhone extends PretendGallery {
  ToldPhone({required bool can})
    : super(count: 300, tick: tick, startAccess: PhotoAccess.full) {
    behind = can;
  }

  final List<String> told = <String>[];
  bool broken = false;

  @override
  Future<bool> goesOnBehind() async {
    if (broken) throw Exception('no');
    return super.goesOnBehind();
  }

  @override
  Future<void> nameSearchBehind({
    required String channelName,
    required String title,
    required String stop,
  }) async {
    if (broken) throw Exception('no');
    told.add('$channelName, $title, $stop');
    await super.nameSearchBehind(
      channelName: channelName,
      title: title,
      stop: stop,
    );
  }

  /// Stop was tapped on the notification after the app was closed. The next
  /// search then ends at once, one time, as in the real engine.
  bool stoppedWhileClosed = false;

  @override
  Stream<ScanProgress> scan({bool fresh = false}) {
    told.add('scan');
    if (stoppedWhileClosed) {
      stoppedWhileClosed = false;
      return Stream<ScanProgress>.value(
        const ScanProgress(
          stage: ScanStage.cancelled,
          done: 0,
          total: 0,
          foundCount: 0,
          foundBytes: 0,
        ),
      );
    }
    return super.scan(fresh: fresh);
  }
}

/// So slow that settling does not reach the end of the search.
const Duration tick = Duration(seconds: 5);

void main() {
  setUpAll(loadFonts);

  late AppText text;
  late MemoryNotes notes;

  Finder button(String label) => find.widgetWithText(KitButton, label);

  String words(AppText text) =>
      '${text.behindChannel}, ${text.scanLooking}, ${text.scanStop}';

  Future<void> search(
    WidgetTester tester,
    ToldPhone phone, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(locale);
    notes = MemoryNotes();
    await tester.pumpWidget(
      GalleryApp(
        engine: phone,
        store: FakeStore(),
        reminders: FakeReminders(),
        notes: notes,
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(button(text.welcomeButton));
    await tester.pumpAndSettle();
    await tester.tap(button(text.welcomeButton));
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

  for (final locale in AppText.supportedLocales) {
    testWidgets('only a phone that can do it says so: $locale', (tester) async {
      for (final can in <bool>[true, false]) {
        await search(tester, ToldPhone(can: can), locale: locale);
        await wait(tester, 10);
        expect(find.text(text.scanBehind), can ? findsOneWidget : findsNothing);
        expect(find.text(text.scanStill), can ? findsNothing : findsOneWidget);
        final navigator = tester.state<NavigatorState>(find.byType(Navigator))
          ..pushNamed('/how').ignore();
        await tester.pumpAndSettle();
        expect(
          find.textContaining(text.howBehind),
          can ? findsOneWidget : findsNothing,
        );
        // The shelves leave this to How it works.
        expect(
          find.textContaining(text.scanCharging),
          can ? findsNothing : findsOneWidget,
        );
        navigator.pop();
        await tester.pumpAndSettle();
        await end(tester);
      }
      // How it works and the policy call the button by its name.
      expect(text.howBehind, contains('“${text.scanStop}”'));
      if (locale.languageCode case 'en' || 'hi' || 'mr') {
        final policy = await rootBundle.loadString(
          'assets/privacy/${locale.languageCode}.txt',
        );
        expect(
          policy.split('\n').singleWhere((l) => l.startsWith('behind: ')),
          contains('“${text.scanStop}”'),
        );
      }
    });
  }

  testWidgets('the phone gets its words before each search, and again in '
      'another language', (tester) async {
    final phone = ToldPhone(can: true);
    await search(tester, phone);
    expect(phone.told, <String>[words(text), 'scan']);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator))
      ..pushNamed('/settings').ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    final hindi = await AppText.delegate.load(const Locale('hi'));
    expect(phone.told, <String>[words(text), 'scan', words(hindi)]);

    await tester.tap(button(hindi.scanStop));
    await wait(tester, 2);
    await tester.tap(button(hindi.scanContinue));
    await tester.pumpAndSettle();
    expect(phone.told.skip(3), <String>[words(hindi), 'scan']);
    await end(tester);
  });

  testWidgets('a phone that does not answer is searched all the same', (
    tester,
  ) async {
    final phone = ToldPhone(can: true)..broken = true;
    await search(tester, phone);
    await wait(tester, 10);
    expect(find.text(text.scanStill), findsOneWidget);
    await wait(tester, 80);
    expect(button(text.scanStop), findsNothing);
    expect(find.byType(ShelfTile), findsWidgets);
  });

  testWidgets("Stop on the phone's notification means the same as in the app", (
    tester,
  ) async {
    final phone = ToldPhone(can: true);
    await search(tester, phone);
    await wait(tester, 10);
    // The engine ends the search. Nothing was tapped in the app.
    await phone.cancelScan();
    await wait(tester, 2);
    expect(find.text(text.scanStopped), findsOneWidget);
    expect(await notes.read('search_stopped'), isNotNull);

    await tester.tap(button(text.scanContinue));
    await wait(tester, 2);
    expect(await notes.read('search_stopped'), isNull);
    expect(find.text(text.scanBehind), findsOneWidget);
    await end(tester);
  });

  testWidgets('Stop on the notification after the app was closed waits for '
      'Continue too', (tester) async {
    final phone = ToldPhone(can: true);
    await search(tester, phone);
    await wait(tester, 30);
    expect(find.byType(ShelfTile), findsWidgets);
    await end(tester);

    phone.stoppedWhileClosed = true;
    await search(tester, phone);
    expect(find.text(text.scanStopped), findsOneWidget);
    expect(await notes.read('search_stopped'), isNotNull);
    // What was found before may be out of date.
    expect(find.byType(ShelfTile), findsNothing);

    await tester.tap(button(text.scanContinue));
    await wait(tester, 2);
    expect(await notes.read('search_stopped'), isNull);
    expect(find.byType(ShelfTile), findsWidgets);
    await end(tester);
  });

  testWidgets('the phone is asked again before each search', (tester) async {
    final phone = ToldPhone(can: true);
    await search(tester, phone);
    expect(find.text(text.scanBehind), findsOneWidget);
    await tester.tap(button(text.scanStop));
    await wait(tester, 2);

    // The person has restricted the app in the phone's settings.
    phone.behind = false;
    await tester.tap(button(text.scanContinue));
    await wait(tester, 2);
    expect(find.text(text.scanBehind), findsNothing);
    expect(find.text(text.scanStill), findsOneWidget);
    await end(tester);
  });
}
