import 'dart:convert';
import 'dart:io';

import 'notice_calendar.dart';

/// The person turned reminders on, with these words in their language.
final class ReminderChoice {
  const ReminderChoice({
    required this.since,
    required this.channelName,
    required this.title,
    required this.body,
    required this.bodyWithoutCount,
  });

  /// When they were turned on.
  final DateTime since;
  final String channelName;
  final String title;

  /// With `{count}` where the number goes.
  final String body;
  final String bodyWithoutCount;
}

/// The person wants to know when this search is done, in these words.
final class SearchNotice {
  const SearchNotice({
    required this.channelName,
    required this.title,
    required this.body,
    required this.bodyWithNone,
  });

  final String channelName;
  final String title;

  /// With `{count}` where the number goes.
  final String body;
  final String bodyWithNone;
}

/// What the reminders remember, in small files.
///
/// They are not in the scan's database, because the daily check runs apart from
/// the app and the two could get in each other's way. The check writes
/// only the notices. The two files about a search are also written by the search
/// that runs without the app.
final class ReminderNotes {
  ReminderNotes(this._folder);

  final Future<String> Function() _folder;

  static const String _choice = 'reminders.json';
  static const String _notices = 'reminder_notices.json';
  static const String _lastClean = 'last_clean.json';
  static const String _lastSearch = 'last_search.json';
  static const String _search = 'search.json';
  static const String _searchNotice = 'search_notice.json';
  static const String _stopped = 'search_stopped.json';

  Future<ReminderChoice?> choice() async {
    if (await _read(_choice) case {
      'since': final int since,
      'channelName': final String channelName,
      'title': final String title,
      'body': final String body,
      'bodyWithoutCount': final String bodyWithoutCount,
    }) {
      return ReminderChoice(
        since: DateTime.fromMillisecondsSinceEpoch(since),
        channelName: channelName,
        title: title,
        body: body,
        bodyWithoutCount: bodyWithoutCount,
      );
    }
    return null;
  }

  Future<void> saveChoice(ReminderChoice choice) => _write(_choice, {
    'since': choice.since.millisecondsSinceEpoch,
    'channelName': choice.channelName,
    'title': choice.title,
    'body': choice.body,
    'bodyWithoutCount': choice.bodyWithoutCount,
  });

  Future<void> forgetChoice() => _delete(_choice);

  Future<List<Notice>> notices() async {
    final saved = await _read(_notices);
    return <Notice>[
      if (saved is List<Object?>)
        for (final entry in saved)
          if (entry case {'festival': final String key, 'at': final int at})
            (festivalKey: key, at: DateTime.fromMillisecondsSinceEpoch(at)),
    ];
  }

  Future<void> saveNotices(List<Notice> notices) => _write(_notices, [
    for (final (:festivalKey, :at) in notices)
      {'festival': festivalKey, 'at': at.millisecondsSinceEpoch},
  ]);

  Future<DateTime?> lastClean() async {
    final at = await _read(_lastClean);
    return at is int ? DateTime.fromMillisecondsSinceEpoch(at) : null;
  }

  Future<void> saveLastClean(DateTime at) =>
      _write(_lastClean, at.millisecondsSinceEpoch);

  /// When a search last came to its end.
  Future<DateTime?> lastSearch() async {
    final at = await _read(_lastSearch);
    return at is int ? DateTime.fromMillisecondsSinceEpoch(at) : null;
  }

  Future<void> saveLastSearch(DateTime at) =>
      _write(_lastSearch, at.millisecondsSinceEpoch);

  /// Whether a search has begun that is neither done nor stopped.
  Future<bool> isSearchOpen() async => await _read(_search) == true;

  Future<void> saveSearchOpen() => _write(_search, true);

  Future<void> forgetSearchOpen() => _delete(_search);

  /// Whether the person has stopped a search that ran without the app, which the
  /// app has not heard of yet.
  Future<bool> isStopUnheard() async => await _read(_stopped) == true;

  Future<void> saveUnheardStop() => _write(_stopped, true);

  Future<void> forgetUnheardStop() => _delete(_stopped);

  Future<SearchNotice?> searchNotice() async {
    if (await _read(_searchNotice) case {
      'channelName': final String channelName,
      'title': final String title,
      'body': final String body,
      'bodyWithNone': final String bodyWithNone,
    }) {
      return SearchNotice(
        channelName: channelName,
        title: title,
        body: body,
        bodyWithNone: bodyWithNone,
      );
    }
    return null;
  }

  Future<void> saveSearchNotice(SearchNotice notice) => _write(_searchNotice, {
    'channelName': notice.channelName,
    'title': notice.title,
    'body': notice.body,
    'bodyWithNone': notice.bodyWithNone,
  });

  Future<void> forgetSearchNotice() => _delete(_searchNotice);

  Future<void> eraseAll() async {
    for (final name in [
      _choice,
      _notices,
      _lastClean,
      _lastSearch,
      _search,
      _searchNotice,
      _stopped,
    ]) {
      await _delete(name);
    }
  }

  Future<File> _file(String name) async => File('${await _folder()}/$name');

  /// Null when there is none, or when it was damaged.
  Future<Object?> _read(String name) async {
    final file = await _file(name);
    try {
      return jsonDecode(await file.readAsString());
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// In one step, so that nobody ever reads half a file.
  Future<void> _write(String name, Object value) async {
    final file = await _file(name);
    final whole = await File('${file.path}.new')
        .writeAsString(jsonEncode(value), flush: true);
    await whole.rename(file.path);
  }

  Future<void> _delete(String name) async {
    final file = await _file(name);
    if (file.existsSync()) await file.delete();
  }
}
