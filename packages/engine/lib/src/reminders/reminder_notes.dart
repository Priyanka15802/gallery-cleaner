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

/// What the reminders remember, in small files.
///
/// They are not in the scan's database, because the daily check runs apart from
/// the app and the two could get in each other's way. Each file has one
/// writer: the check writes the notices, the app the rest.
final class ReminderNotes {
  ReminderNotes(this._folder);

  final Future<String> Function() _folder;

  static const String _choice = 'reminders.json';
  static const String _notices = 'reminder_notices.json';
  static const String _lastClean = 'last_clean.json';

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

  Future<void> eraseAll() async {
    for (final name in [_choice, _notices, _lastClean]) {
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
