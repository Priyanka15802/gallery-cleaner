import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/reminders/real_reminders.dart';
import 'package:engine/src/reminders/reminder_messages.g.dart';
import 'package:engine/src/scan/later_search_messages.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import '../scan/fake_phone.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late FakePhone phone;

  void greetings(int count, {String words = 'Good Morning\nHave a nice day'}) {
    phone = FakePhone({
      for (var id = 1; id <= count; id++)
        id: FakeImage(words: words, bytes: 1000 + id),
    });
    addTearDown(phone.throwAway);
    phone.notices.isOnScreen = true;
  }

  setUp(() => greetings(40));

  /// A new one each time, because app and search share only the files.
  RealReminders reminders() => RealReminders(
    phone: phone,
    notices: phone.notices,
    loadRules: () async => readRuleBook(),
  );
  Future<ReminderStatus> tell({String title = 'Done'}) =>
      reminders().tellWhenDone(
        channelName: 'Search finished',
        title: title,
        body: 'Picked: {count}',
        bodyWithNone: 'None picked',
      );
  Future<ReminderStatus> status() => reminders().searchNotice();

  /// Runs [once] when the first images are read, and then closes the app or
  /// goes on to the end.
  Future<void> search(
    RealEngine engine, {
    Future<void> Function()? once,
    bool closeApp = false,
    bool fresh = false,
  }) async {
    var isFirst = true;
    await for (final now in engine.scan(fresh: fresh)) {
      if (now.stage != ScanStage.reading || now.done < 8 || !isFirst) continue;
      isFirst = false;
      await once?.call();
      if (closeApp) break;
    }
    if (closeApp) phone.notices.isOnScreen = false;
  }

  Future<int> ticked(RealEngine engine) async => (await engine.shelves())
      .fold<int>(0, (sum, shelf) => sum + shelf.tickedCount);

  test('one notice when the search ends without the app', () async {
    await search(phone.engine(), once: tell, closeApp: true);
    expect(await status(), ReminderStatus.on);
    expect(phone.notices.shown, isEmpty);

    expect(await phone.closedEngine().finishSearch(), SearchState.over);
    final shown = phone.notices.shown.single;
    expect(shown.kind, NoticeKind.search);
    expect(shown.channel, 'Search finished');
    expect(shown.title, 'Done');
    final count = await ticked(phone.engine());
    expect(count, greaterThan(0));
    expect(shown.body, 'Picked: $count');
    expect(await status(), ReminderStatus.off);

    // Whatever runs afterwards.
    await phone.closedEngine().finishSearch();
    await search(phone.engine());
    expect(phone.notices.shown, hasLength(1));
  });

  test('whoever asks at the first word of a search is told, too', () async {
    var isFirst = true;
    await for (final _ in phone.engine().scan()) {
      if (!isFirst) continue;
      isFirst = false;
      expect(await tell(), ReminderStatus.on);
      phone.notices.isOnScreen = false;
    }
    expect(phone.notices.shown, hasLength(1));
  });

  test('nothing when the person did not ask for it', () async {
    await search(phone.engine(), closeApp: true);
    await phone.closedEngine().finishSearch();
    expect(phone.notices.shown, isEmpty);
    expect(phone.notices.asked, 0);
  });

  test('nothing when the person took it back', () async {
    await search(phone.engine(), once: tell, closeApp: true);
    await reminders().dontTell();
    expect(await status(), ReminderStatus.off);
    await phone.closedEngine().finishSearch();
    expect(phone.notices.shown, isEmpty);
  });

  test('other words when nothing is picked', () async {
    greetings(20, words: '');
    await search(phone.engine(), once: tell, closeApp: true);
    await phone.closedEngine().finishSearch();
    expect(await ticked(phone.engine()), 0);
    expect(phone.notices.shown.single.body, 'None picked');
  });

  test('one notice when the search ends behind another app', () async {
    await search(
      phone.engine(),
      once: () async {
        await tell();
        phone.notices.isOnScreen = false;
      },
    );
    expect(phone.notices.shown, hasLength(1));
  });

  test('nothing while the app is open, and off at once', () async {
    ReminderStatus? atTheEnd;
    await for (final now in phone.engine().scan()) {
      if (now.stage == ScanStage.reading && now.done == 8) await tell();
      if (now.stage == ScanStage.done) atTheEnd = await status();
    }
    expect(atTheEnd, ReminderStatus.off);
    // The next search does not begin with it either.
    phone.notices.isOnScreen = false;
    await search(phone.engine());
    expect(phone.notices.shown, isEmpty);
  });

  test('a search that the app goes on with keeps it', () async {
    await search(phone.engine(), once: tell, closeApp: true);
    phone.notices.isOnScreen = true;
    ReminderStatus? later;
    await search(
      phone.engine(),
      once: () async => later = await status(),
      closeApp: true,
    );
    expect(later, ReminderStatus.on);
    await phone.closedEngine().finishSearch();
    expect(phone.notices.shown, hasLength(1));
  });

  test('a fresh search does not', () async {
    await search(phone.engine(), once: tell, closeApp: true);
    await search(phone.engine(), fresh: true);
    expect(phone.notices.shown, isEmpty);
  });

  test('Stop ends it', () async {
    final engine = phone.engine();
    await search(
      engine,
      once: () async {
        await tell();
        await engine.cancelScan();
      },
    );
    expect(await status(), ReminderStatus.off);
    expect(await tell(), ReminderStatus.off);
    phone.notices.isOnScreen = false;
    await search(phone.engine());
    expect(phone.notices.shown, isEmpty);
  });

  test('Stop before the search has begun leaves nothing open', () async {
    final engine = phone.engine();
    final running = engine.scan().drain<void>();
    await Future<void>.value();
    await engine.cancelScan();
    await running;
    expect(await tell(), ReminderStatus.off);
  });

  test('it waits when the phone stops the search without the app', () async {
    await search(phone.engine(), once: tell, closeApp: true);
    final closed = phone.closedEngine();
    final before = phone.opened.length;
    phone.beforeOpening = (_) async {
      if (phone.opened.length == before + 8) await closed.cancelScan();
    };
    expect(await closed.finishSearch(), SearchState.unfinished);
    expect(phone.notices.shown, isEmpty);
    expect(await status(), ReminderStatus.on);
    phone.beforeOpening = null;
    await phone.closedEngine().finishSearch();
    expect(phone.notices.shown, hasLength(1));
  });

  test('nothing to wait for without a search', () async {
    expect(await tell(), ReminderStatus.off);
    expect(phone.notices.asked, 0);
    await search(phone.engine());
    expect(await tell(), ReminderStatus.off);
  });

  test('the phone asks only when it has to', () async {
    phone.notices
      ..allowed = false
      ..answer = true;
    await search(
      phone.engine(),
      once: () async {
        expect(await tell(), ReminderStatus.on);
        // Another language.
        expect(await tell(title: 'Fertig'), ReminderStatus.on);
      },
      closeApp: true,
    );
    expect(phone.notices.asked, 1);
    await phone.closedEngine().finishSearch();
    expect(phone.notices.shown.single.title, 'Fertig');
  });

  test('blocked, until the person allows it in the settings', () async {
    phone.notices
      ..allowed = false
      ..answer = false;
    await search(
      phone.engine(),
      once: () async => expect(await tell(), ReminderStatus.blocked),
      closeApp: true,
    );
    expect(await status(), ReminderStatus.blocked);
    phone.notices.allowed = true;
    expect(await status(), ReminderStatus.on);
    phone.notices.allowed = false;
    await phone.closedEngine().finishSearch();
    expect(phone.notices.shown, isEmpty);
    expect(await status(), ReminderStatus.off);
  });

  test('off when the search ends while the phone asks', () async {
    phone.notices
      ..allowed = false
      ..answer = true;
    await search(
      phone.engine(),
      once: () async {
        phone.notices.whileAsking = reminders().searchStopped;
        expect(await tell(), ReminderStatus.off);
      },
      closeApp: true,
    );
  });

  test('opening the app takes the notice away', () async {
    await search(phone.engine(), once: tell, closeApp: true);
    await phone.closedEngine().finishSearch();
    phone.notices.removed.clear();
    await status();
    expect(phone.notices.removed, isEmpty);
    phone.notices.isOnScreen = true;
    await status();
    expect(phone.notices.removed, [NoticeKind.search]);
  });

  test('erasing the data forgets it', () async {
    await search(phone.engine(), once: tell, closeApp: true);
    phone.notices.isOnScreen = true;
    await phone.engine().wipeAppData();
    expect(await status(), ReminderStatus.off);
    expect(
      phone.folder.listSync().where((file) => file.path.contains('search')),
      isEmpty,
    );
    expect(phone.notices.removed, contains(NoticeKind.search));
  });

  test('a search ends well when its notice cannot be noted', () async {
    final before = FlutterError.onError;
    final errors = <FlutterErrorDetails>[];
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = before);
    // A folder in the place of the file, as if the phone were full.
    Directory('${phone.folder.path}/search.json.new').createSync();
    final end = await phone.engine().scan().last;
    expect(end.stage, ScanStage.done);
    expect(errors, hasLength(1));
  });
}
