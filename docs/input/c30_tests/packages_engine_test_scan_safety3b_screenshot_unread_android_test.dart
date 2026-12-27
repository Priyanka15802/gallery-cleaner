// C30, second part (27 December 2026). Copy to
// packages/engine/test/scan/safety3b_screenshot_unread_android_test.dart and
// run `flutter test test/scan/safety3b_screenshot_unread_android_test.dart` in
// packages/engine. It fails on main at d74061f.
//
// On an iPhone, a screenshot on which nothing could be read, or on which
// there is writing that neither reader knows (Tamil, Telugu, Bengali,
// Gujarati), has `hasUnreadWords` (`iphone_words.dart:39-44`), and
// `DecisionRules.isOldScreenshot` never offers it. On Android nothing sets it:
// `_PhoneImages.open` in `real_engine.dart` returns `OpenedImage(row: row)`
// and the Devanagari reader gives only text. So a chat in Tamil over a photo
// wallpaper, of which the reader gets nothing, looks like "a picture with
// hardly a word on it" and is offered under "Screenshots", where "Tick all"
// beside its year ticks it. The page says that chats are left out.
//
// The opener below stands for Android's: a preview like a photo, and the
// words that the phone's reader returns.
import 'dart:math';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/src/bin/phone_bin.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/reminders/real_reminders.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:engine/src/videos/phone_videos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_phone.dart';

class _AndroidLikeOpener implements ImageSource {
  _AndroidLikeOpener(this.phone);

  final FakePhone phone;

  @override
  Future<String?> contentKey(String id) async => 'only $id';

  @override
  Future<OpenedImage?> open(String id) async => OpenedImage(
    // As `_PhoneImages.open`: no word about unread writing.
    row: SafetyRow(
      isFavourite: false,
      cameraMake: null,
      cameraModel: null,
      hasExposure: false,
      faces: <FaceBox>[],
      previewWidth: 64,
      previewHeight: 64,
      previewRgba: _photo(int.parse(id)),
    ),
  );

  @override
  Future<CloserLook?> lookCloser(String id) async => const CloserLook();

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;

  @override
  Future<String?> words(String id, {double top = 0, double bottom = 1}) async =>
      phone.images[int.parse(id)]?.words;
}

/// Grain everywhere, like a photo used as a chat's wallpaper.
Uint8List _photo(int seed) {
  final random = Random(seed);
  final rgba = Uint8List(64 * 64 * 4);
  for (var i = 0; i < 64 * 64; i++) {
    rgba[i * 4] = random.nextInt(256);
    rgba[i * 4 + 1] = random.nextInt(256);
    rgba[i * 4 + 2] = random.nextInt(256);
    rgba[i * 4 + 3] = 255;
  }
  return rgba;
}

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'a screenshot whose writing Android could not read is not offered',
    () async {
      final phone = FakePhone({
        // A chat in Tamil over a photo: the Devanagari reader finds nothing.
        1: FakeImage(
          words: '',
          folder: 'Pictures/Screenshots/',
          addedAt: DateTime(2024, 3, 9, 8),
        ),
      });
      addTearDown(phone.throwAway);
      final engine = RealEngine(
        later: phone.later,
        phone: phone,
        images: _AndroidLikeOpener(phone),
        bin: AndroidBin(phone.bin),
        videos: AndroidVideos(phone.videos, 2),
        databases: databaseFactoryFfiNoIsolate,
        reminders: RealReminders(phone: phone, notices: phone.notices),
        condition: phone.condition,
        askEvery: const Duration(milliseconds: 5),
        loadRules: () async => readRuleBook(),
      );
      expect((await engine.scan().last).stage, ScanStage.done);
      expect(await engine.screenshots(), isEmpty);
    },
  );
}
