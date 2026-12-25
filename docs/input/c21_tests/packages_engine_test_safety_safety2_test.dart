// Track C, task C21: a second look at safety. Each test here fails on main of
// 25 December 2026 (7f55d28) and passes once the way is closed. See
// docs/input/safety2.md. Copy it to packages/engine/test/safety/safety2_test.dart.

import 'package:contracts/contracts.dart';
import 'package:engine/src/bin/phone_bin.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/reminders/real_reminders.dart';
import 'package:engine/src/videos/phone_videos.dart';
import 'package:engine/src/videos/video_messages.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import '../scan/fake_phone.dart';
import '../videos/fake_videos.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  // Finding 1 in safety2.md.
  test('a video the person filed in a folder of their own is not ticked, '
      'as an image there is not', () async {
    // WhatsApp saved a wedding video. A week later the person copied it, with
    // its WhatsApp name, into a folder they made for the wedding.
    const name = 'VID-20260601-WA0001.mp4';
    final phone = FakePhone({
      1: FakeImage(
        isVideo: true,
        name: name,
        bytes: 5000,
        content: 'wedding',
        addedAt: DateTime(2026, 6, 1),
      ),
      2: FakeImage(
        isVideo: true,
        name: name,
        bytes: 5000,
        content: 'wedding',
        folder: 'Movies/Wedding/',
        addedAt: DateTime(2026, 6, 8),
      ),
    });
    addTearDown(phone.throwAway);
    final engine = RealEngine(
      later: FakeLater(),
      phone: phone,
      bin: AndroidBin(phone.bin),
      videos: AndroidVideos(_NamedVideos(phone), 2),
      databases: databaseFactoryFfiNoIsolate,
      reminders: RealReminders(phone: phone, notices: phone.notices),
      loadRules: () async => readRuleBook(),
    );
    await engine.scanVideos().drain<void>();
    final own = (await engine.videos()).singleWhere((f) => f.item.id == '2');

    expect(
      own.tickedInAdvance,
      isFalse,
      reason:
          'the copy in "Movies/Wedding" is ticked as an extra copy and goes '
          'to the bin with the next Move, while an image in the same place is '
          'kept safe with "You chose to keep it" (A21)',
    );
    expect(own.guards, contains(Guard.keptByUser));
  });
}

/// The videos of a [FakePhone], with the file names it was given.
class _NamedVideos extends FakeVideos {
  _NamedVideos(super.phone);

  @override
  Future<List<VideoRow>> list(int? beforeId, int limit) async => <VideoRow>[
    for (final row in await super.list(beforeId, limit))
      row..name = phone.images[row.id]?.name ?? row.name,
  ];
}
