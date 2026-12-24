import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/phone_reminders.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

late AppText text;

/// Writes down what it is asked, and can fail.
class ToldReminders implements PhoneReminders {
  ToldReminders({this.state = ReminderState.off});

  ReminderState state;
  ReminderState answer = ReminderState.on;
  bool broken = false;
  final List<String> titles = <String>[];
  final List<String> bodies = <String>[];

  @override
  Future<ReminderState> status() async => state;

  @override
  Future<ReminderState> turnOn({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithoutCount,
  }) async {
    if (broken) throw Exception('no');
    titles.add(title);
    bodies.add(body);
    return state = answer;
  }

  @override
  Future<void> turnOff() async {
    if (broken) throw Exception('no');
    state = ReminderState.off;
  }
}

/// A store whose answer changes when the test says so.
class ToldStore extends FakeStore {
  ToldStore(this.now);

  ProStatus now;
  final StreamController<ProStatus> _news =
      StreamController<ProStatus>.broadcast();

  void say(ProStatus status) => _news.add(now = status);

  @override
  Stream<ProStatus> status() async* {
    yield now;
    yield* _news.stream;
  }
}

class CountedGallery extends PretendGallery {
  CountedGallery()
    : super(count: 10, tick: Duration.zero, startAccess: PhotoAccess.full);

  int opened = 0;

  @override
  Future<void> openSystemSettings() async => opened++;
}

Future<void> open(
  WidgetTester tester, {
  PhoneReminders? reminders,
  ProStatus pro = ProStatus.pro,
  StoreApi? store,
  EngineApi? engine,
  PhoneNotes? notes,
  String route = '/settings',
}) async {
  tester.view
    ..physicalSize = const Size(360, 3000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(const Locale('en'));
  await tester.pumpWidget(
    GalleryApp(
      key: UniqueKey(),
      engine: engine ?? CountedGallery(),
      store: store ?? ToldStore(pro),
      reminders: reminders,
      notes: notes,
      locale: const Locale('en'),
    ),
  );
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamed(route)
      .ignore();
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String words) async {
  await tester.tap(find.text(words));
  await tester.pumpAndSettle();
}

bool isOn(WidgetTester tester) =>
    tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

void main() {
  testWidgets('are turned on and off, and remembered', (tester) async {
    final notes = MemoryNotes();
    await open(tester, reminders: PretendReminders(notes), notes: notes);
    expect(isOn(tester), isFalse);
    await tap(tester, text.remindersTitle);
    expect(isOn(tester), isTrue);

    await open(tester, reminders: PretendReminders(notes), notes: notes);
    expect(isOn(tester), isTrue);
    await tap(tester, text.remindersTitle);
    expect(isOn(tester), isFalse);
  });

  testWidgets('hand over the place for the count untouched', (tester) async {
    final reminders = ToldReminders();
    await open(tester, reminders: reminders);
    await tap(tester, text.remindersTitle);
    expect(reminders.bodies.single, contains('{count}'));
    expect(reminders.titles.single, text.reminderNoticeTitle);
  });

  for (final pro in <ProStatus>[ProStatus.free, ProStatus.unknown]) {
    testWidgets('lead to Pro without it: ${pro.name}', (tester) async {
      final reminders = ToldReminders();
      await open(tester, reminders: reminders, pro: pro);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.textContaining(text.remindersPro), findsOneWidget);
      await tap(tester, text.remindersTitle);
      expect(find.text(text.proReminders), findsOneWidget);
      expect(reminders.titles, isEmpty);
    });
  }

  testWidgets('can be turned off while the store is silent', (tester) async {
    final reminders = ToldReminders(state: ReminderState.on);
    await open(tester, reminders: reminders, pro: ProStatus.unknown);
    expect(isOn(tester), isTrue);
    await tap(tester, text.remindersTitle);
    expect(reminders.state, ReminderState.off);
  });

  testWidgets('stop when the payment was given back', (tester) async {
    final reminders = ToldReminders(state: ReminderState.on);
    final store = ToldStore(ProStatus.pro);
    await open(tester, reminders: reminders, store: store);
    expect(reminders.state, ReminderState.on);
    store.say(ProStatus.free);
    await tester.pumpAndSettle();
    expect(reminders.state, ReminderState.off);
    expect(find.byType(SwitchListTile), findsNothing);
  });

  testWidgets('say when the phone blocks them, and notice when it no longer '
      'does', (tester) async {
    final reminders = ToldReminders()..answer = ReminderState.blocked;
    final engine = CountedGallery();
    await open(tester, reminders: reminders, engine: engine);
    await tap(tester, text.remindersTitle);
    expect(find.text(text.remindersBlocked), findsOneWidget);
    await tap(tester, text.permissionOpenSettings);
    expect(engine.opened, 1);

    // Allowed there, then back in the app.
    reminders.state = reminders.answer = ReminderState.on;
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
    await tester.pumpAndSettle();
    expect(find.text(text.remindersBlocked), findsNothing);
    expect(isOn(tester), isTrue);
  });

  testWidgets('learn the new words when the language changes', (tester) async {
    final reminders = ToldReminders();
    await open(tester, reminders: reminders);
    await tap(tester, text.remindersTitle);
    await tap(tester, 'हिन्दी');
    final hindi = await AppText.delegate.load(const Locale('hi'));
    expect(reminders.titles.last, hindi.reminderNoticeTitle);
    expect(reminders.titles.length, 2);
  });

  testWidgets('never ask by themselves when they are off', (tester) async {
    final reminders = ToldReminders();
    await open(tester, reminders: reminders);
    await tap(tester, 'हिन्दी');
    expect(reminders.titles, isEmpty);
  });

  testWidgets('say so when it did not work, and can be tried again', (
    tester,
  ) async {
    final reminders = ToldReminders()..broken = true;
    await open(tester, reminders: reminders);
    await tap(tester, text.remindersTitle);
    expect(find.text(text.remindersFailed), findsOneWidget);
    expect(isOn(tester), isFalse);
    reminders.broken = false;
    await tap(tester, text.remindersTitle);
    expect(isOn(tester), isTrue);
  });

  testWidgets("end when the app's data is erased", (tester) async {
    final reminders = ToldReminders(state: ReminderState.on);
    await open(tester, reminders: reminders);
    await tap(tester, text.eraseTitle);
    await tester.tap(find.widgetWithText(KitButton, text.eraseNow));
    await tester.pumpAndSettle();
    expect(find.text(text.eraseDone), findsOneWidget);
    expect(reminders.state, ReminderState.off);
  });

  testWidgets('are not offered by a build that has none', (tester) async {
    await open(tester);
    expect(find.text(text.remindersTitle), findsNothing);
    expect(find.text(text.sourceTitle), findsOneWidget);
    await open(tester, pro: ProStatus.free, route: '/pro');
    expect(find.text(text.proReminders), findsNothing);
  });

  group('stop it at the source', () {
    testWidgets('has the steps for Android', (tester) async {
      await open(tester);
      await tap(tester, text.sourceTitle);
      expect(find.text(text.sourceUntick), findsOneWidget);
      expect(find.text(text.sourceGroupAndroid), findsOneWidget);
      expect(find.text(text.sourceNever), findsNothing);
      expect(find.text(text.sourceGroupIphone), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('has the steps for an iPhone', (tester) async {
      await open(tester);
      await tap(tester, text.sourceTitle);
      expect(find.text(text.sourceNever), findsOneWidget);
      expect(find.text(text.sourceGroupIphone), findsOneWidget);
      expect(find.text(text.sourceUntick), findsNothing);
      expect(find.text(text.sourceGroupAndroid), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });
}
