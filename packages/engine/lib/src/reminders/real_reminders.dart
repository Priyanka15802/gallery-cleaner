import 'dart:ui';

import 'package:contracts/contracts.dart';
import 'package:flutter/widgets.dart';

import '../gallery/gallery_reader.dart';
import '../gallery/photo_access.dart';
import '../messages.g.dart';
import '../rules/load_rule_book.dart';
import '../rules/rule_book.dart';
import 'notice_calendar.dart';
import 'reminder_messages.g.dart';
import 'reminder_notes.dart';

/// Android starts this once a day while it charges, without the app's screens.
/// `FestivalCheckService.kt` knows it by its name and by this file's.
@pragma('vm:entry-point')
Future<void> festivalCheck() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    await RealReminders().checkToday();
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'engine',
        context: ErrorDescription('while looking for new festival forwards'),
      ),
    );
  } finally {
    await FestivalCheckApi().finished();
  }
}

/// Quiet notices after a festival. Android counts first and stays silent when
/// little has come in. An iPhone gives no dependable time for that, so there
/// the notices are planned from the calendar.
///
/// Also the one notice when a search has finished without the app.
class RealReminders implements ReminderApi, SearchNoticeApi {
  RealReminders({
    PhoneApi? phone,
    @visibleForTesting ReminderPhoneApi? notices,
    @visibleForTesting Future<RuleBook> Function() loadRules = loadRuleBook,
    @visibleForTesting DateTime Function() now = DateTime.now,
  }) : this._(
         phone ?? PhoneApi(),
         notices ?? ReminderPhoneApi(),
         loadRules,
         now,
       );

  RealReminders._(this._phone, this._notices, this._loadRules, this._now);

  final PhoneApi _phone;
  final ReminderPhoneApi _notices;
  final Future<RuleBook> Function() _loadRules;
  final DateTime Function() _now;
  late final ReminderNotes _notes = ReminderNotes(_phone.privateFolder);

  /// Fewer new images than this are not worth a notice.
  static const int fewest = 20;

  /// For planned notices: far enough for a person who rarely opens the app.
  static const int _daysAhead = 365;
  static const int _hour = 10;

  static const Set<MediaSource> _chats = <MediaSource>{
    MediaSource.whatsapp,
    MediaSource.whatsappBusiness,
    MediaSource.telegram,
  };

  bool _isArranged = false;

  @override
  Future<ReminderStatus> status() async {
    final choice = await _notes.choice();
    if (choice == null) return ReminderStatus.off;
    // The phone forgets the daily check when the person force-stops the app.
    if (!_isArranged) await _arrange(choice);
    return _statusOf(NoticeKind.festival);
  }

  Future<ReminderStatus> _statusOf(NoticeKind kind) async =>
      await _notices.noticesAllowed(kind)
      ? ReminderStatus.on
      : ReminderStatus.blocked;

  @override
  Future<ReminderStatus> turnOn({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithoutCount,
  }) async {
    final choice = ReminderChoice(
      since: _unlessAhead((await _notes.choice())?.since) ?? _now(),
      channelName: channelName,
      title: title,
      body: body,
      bodyWithoutCount: bodyWithoutCount,
    );
    await _notes.saveChoice(choice);
    final allowed = await _notices.askToAllowNotices(NoticeKind.festival);
    await _arrange(choice);
    return allowed ? ReminderStatus.on : ReminderStatus.blocked;
  }

  @override
  Future<void> turnOff() async {
    await _notes.forgetChoice();
    _isArranged = false;
    if (await _notices.checksWhileClosed()) {
      await _notices.checkEveryDay(false);
    } else {
      await _notices.planNotices(<PlannedNotice>[]);
      await _notes.saveNotices(await _past());
    }
  }

  /// The person has just moved images to the bin. This never fails, because
  /// the images have moved whether or not we can note it, for example on a full
  /// phone.
  Future<void> cleaned() => _withoutFailing(
    'while noting the last clean',
    () => _notes.saveLastClean(_now()),
  );

  static Future<void> _withoutFailing(
    String what,
    Future<void> Function() step,
  ) async {
    try {
      await step();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'engine',
          context: ErrorDescription(what),
        ),
      );
    }
  }

  /// Turns every notice off and forgets everything about them.
  Future<void> wipe() async {
    await turnOff();
    await _notes.eraseAll();
    await _notices.removeNotice(NoticeKind.search);
  }

  @override
  Future<ReminderStatus> searchNotice() async {
    // Whoever looks at the app does not need to be told any more.
    if (await _notices.isAppOnScreen()) {
      await _notices.removeNotice(NoticeKind.search);
    }
    if (!await _notes.isSearchOpen() || await _notes.searchNotice() == null) {
      return ReminderStatus.off;
    }
    return _statusOf(NoticeKind.search);
  }

  /// Without a search that is still open there is nothing to wait for, and the
  /// answer is `off`.
  @override
  Future<ReminderStatus> tellWhenDone({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithNone,
  }) async {
    await _notes.saveSearchNotice(
      SearchNotice(
        channelName: channelName,
        title: title,
        body: body,
        bodyWithNone: bodyWithNone,
      ),
    );
    // Looked up afterwards, because the search may end at this very moment.
    if (!await _notes.isSearchOpen()) {
      await _notes.forgetSearchNotice();
      return ReminderStatus.off;
    }
    if (!await _notices.noticesAllowed(NoticeKind.search)) {
      await _notices.askToAllowNotices(NoticeKind.search);
    }
    // The search may have ended while the phone asked.
    return searchNotice();
  }

  @override
  Future<void> dontTell() => _notes.forgetSearchNotice();

  /// The app searches. A notice belongs to one search, so only a search that
  /// goes on keeps it. None of these three ever fails, because a search matters
  /// more than its notice.
  Future<void> searchBegins({required bool fresh}) =>
      _withoutFailing('while noting that a search begins', () async {
        if (!fresh && await _notes.isSearchOpen()) return;
        await _notes.forgetSearchNotice();
        await _notes.saveSearchOpen();
      });

  /// The person has stopped a search that ran without the app.
  Future<void> stoppedWithoutApp() => _withoutFailing(
    'while noting that a search was stopped',
    _notes.saveUnheardStop,
  );

  /// Whether the app has yet to hear of such a stop. Says so only once.
  Future<bool> hearOfStop() async {
    var isNews = false;
    await _withoutFailing(
      'while looking whether a search was stopped',
      () async {
        isNews = await _notes.isStopUnheard();
        await _notes.forgetUnheardStop();
      },
    );
    return isNews;
  }

  /// The person has stopped the search.
  Future<void> searchStopped() =>
      _withoutFailing('while noting that a search was stopped', _forgetSearch);

  /// Tells the person, if they asked for it and are not looking. [picked] counts
  /// the images that are ticked.
  Future<void> searchDone(Future<int> Function() picked) async {
    await _withoutFailing(
      'while noting the last search',
      () => _notes.saveLastSearch(_now()),
    );
    await _withoutFailing('while telling that a search is done', () async {
      final notice = await _forgetSearch();
      if (notice == null ||
          await _notices.isAppOnScreen() ||
          !await _notices.noticesAllowed(NoticeKind.search)) {
        return;
      }
      final count = await picked();
      await _notices.showNotice(
        NoticeKind.search,
        notice.channelName,
        notice.title,
        count == 0
            ? notice.bodyWithNone
            : notice.body.replaceAll('{count}', '$count'),
      );
    });
  }

  /// Forgotten before anything is shown: no notice is better than two. The
  /// search goes first, see [tellWhenDone].
  Future<SearchNotice?> _forgetSearch() async {
    await _notes.forgetSearchOpen();
    final notice = await _notes.searchNotice();
    await _notes.forgetSearchNotice();
    return notice;
  }

  /// Shows a notice if today is a day for one and enough has come in. Returns
  /// what it did in a few words, for the lab app.
  Future<String> checkToday() async {
    final choice = await _notes.choice();
    if (choice == null) return 'Reminders are off.';
    if (!await _notices.checksWhileClosed()) {
      return 'This phone plans its notices ahead.';
    }
    if (!await _notices.noticesAllowed(NoticeKind.festival)) {
      return 'Notices are not allowed.';
    }

    final calendar = NoticeCalendar((await _loadRules()).festivals);
    final shown = await _notes.notices();
    final due = calendar.dueOn(_now(), shown);
    if (due == null) return 'No notice is due today.';
    final key = due.key;

    final access = photoAccessFrom(await _phone.permissionFacts());
    if (access != PhotoAccess.full && access != PhotoAccess.selectedOnly) {
      return 'The gallery cannot be read.';
    }
    final seen = await _countFrom(choice, due);
    final times = <DateTime>[
      for (final notice in shown) ?_unlessAhead(notice.at),
    ];
    // What the person was told about before is no reason for a new notice.
    final news = times.fold(seen, _later);
    final (:sinceSeen, :sinceNews) = await _count(seen, news);
    if (sinceNews < fewest) return 'Only $sinceNews new images for $key.';

    // The person may have turned reminders off while we were counting.
    if (await _notes.choice() == null) return 'Reminders are off.';
    // Noted first: one notice too few is better than one too many.
    await _notes.saveNotices(<Notice>[
      ...shown,
      (festivalKey: key, at: _now()),
    ]);
    await _notices.showNotice(
      NoticeKind.festival,
      choice.channelName,
      choice.title,
      choice.body.replaceAll('{count}', '$sinceSeen'),
    );
    return 'Told the person about $sinceSeen images after $key.';
  }

  /// The last clean or finished search, whichever came later, because the app
  /// itself then says how many are new "since last time". Or else when reminders
  /// were turned on. When the clock was ahead at that moment, only the images
  /// since the festival began count.
  Future<DateTime> _countFrom(ReminderChoice choice, DueFestival due) async {
    final noted = <DateTime>[
      ?await _notes.lastClean(),
      ?await _notes.lastSearch(),
    ];
    final since = _unlessAhead(choice.since);
    if (noted.isEmpty) return since ?? due.start;
    final seen = <DateTime>[for (final at in noted) ?_unlessAhead(at)];
    if (seen.isNotEmpty) return seen.reduce(_later);
    return since != null && since.isAfter(due.start) ? since : due.start;
  }

  static DateTime _later(DateTime a, DateTime b) => b.isAfter(a) ? b : a;

  /// A time that is still to come was noted while the phone's clock was ahead,
  /// and says nothing.
  DateTime? _unlessAhead(DateTime? noted) =>
      noted == null || noted.isAfter(_now()) ? null : noted;

  /// Images that others sent on a chat app and that arrived after these times.
  Future<({int sinceSeen, int sinceNews})> _count(
    DateTime seen,
    DateTime news,
  ) async {
    var sinceSeen = 0;
    var sinceNews = 0;
    await for (final page in GalleryReader(_phone).pages()) {
      var isAllOld = true;
      for (final GalleryImage(:item, :folder) in page) {
        if (!item.addedAt.isAfter(seen)) continue;
        isAllOld = false;
        if (!_chats.contains(item.source) || _isSent(folder)) continue;
        sinceSeen++;
        if (item.addedAt.isAfter(news)) sinceNews++;
      }
      // The last added come first.
      if (isAllOld) break;
    }
    return (sinceSeen: sinceSeen, sinceNews: sinceNews);
  }

  /// WhatsApp keeps what the person sent in a folder called `Sent`.
  static bool _isSent(String folder) =>
      folder.toLowerCase().split('/').contains('sent');

  Future<void> _arrange(ReminderChoice choice) async {
    if (await _notices.checksWhileClosed()) {
      await _notices.checkEveryDay(true);
    } else {
      await _plan(choice);
    }
    _isArranged = true;
  }

  Future<void> _plan(ReminderChoice choice) async {
    final calendar = NoticeCalendar((await _loadRules()).festivals);
    final now = _now();
    final past = await _past();
    final planned = calendar.plan(
      DateTime(now.year, now.month, now.day + (now.hour < _hour ? 0 : 1)),
      past,
      days: _daysAhead,
      hour: _hour,
    );
    await _notices.planNotices(<PlannedNotice>[
      for (final (festivalKey: _, :at) in planned)
        PlannedNotice(
          year: at.year,
          month: at.month,
          day: at.day,
          hour: at.hour,
          title: choice.title,
          body: choice.bodyWithoutCount,
        ),
    ]);
    await _notes.saveNotices(<Notice>[...past, ...planned]);
  }

  /// Planned notices whose time has come were shown by the phone.
  Future<List<Notice>> _past() async {
    final now = _now();
    return <Notice>[
      for (final notice in await _notes.notices())
        if (!notice.at.isAfter(now)) notice,
    ];
  }
}
