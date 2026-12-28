// B61 (28 December 2026). Copy to packages/engine/test/scan/b61_answers_test.dart
// and run `flutter test test/scan/b61_answers_test.dart` in packages/engine.
// All four fail on main at 6747098.
//
// Findings 1 and 2 of B61 in docs/input/for_track_a.md: an answer that never
// comes from the phone, and a file whose comparison ends in an unusual error.
import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';

/// How long one image may hold up a search here. If you choose a longer time
/// for the phone's answer, raise this too.
const Duration patience = Duration(seconds: 40);

void main() {
  setUpAll(sqfliteFfiInit);

  // The engine reports an error that ends a search. Here only the end counts.
  void silenceReports() {
    final before = FlutterError.onError;
    FlutterError.onError = (_) {};
    addTearDown(() => FlutterError.onError = before);
  }

  FakePhone greetings(int count, {bool isVideo = false, bool twice = false}) {
    final phone = FakePhone(<int, FakeImage>{
      for (var id = 1; id <= count; id++)
        id: FakeImage(
          words: morning,
          isVideo: isVideo,
          content: 'file $id',
          // With [twice], two files share each size, so they are compared.
          bytes: 1000 + (twice ? id ~/ 2 : id),
          addedAt: DateTime(2026, 6, 10, 8, id),
        ),
    });
    addTearDown(phone.throwAway);
    return phone;
  }

  group('one image for which the phone never answers', () {
    test('does not keep the search from its end', () async {
      final phone = greetings(12);
      phone.beforeOpening = (id) =>
          id == 7 ? Completer<void>().future : Future<void>.value();
      ScanProgress? last;
      final search = phone.engine().scan().listen((now) => last = now);
      final isOver = await Future.any(<Future<bool>>[
        search.asFuture<void>().then((_) => true),
        Future<bool>.delayed(patience, () => false),
      ]);
      expect(isOver, isTrue, reason: 'it still waits, at ${last?.done} of 12');
      expect(last!.stage, ScanStage.done);
      expect(last!.foundCount, 11);
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('does not keep Stop from working', () async {
      final phone = greetings(12);
      final isStuck = Completer<void>();
      phone.beforeOpening = (id) async {
        if (id != 7) return;
        isStuck.complete();
        await Completer<void>().future;
      };
      final engine = phone.engine();
      ScanProgress? last;
      final over = engine.scan().listen((now) => last = now).asFuture<void>();
      await isStuck.future;
      await engine.cancelScan();
      final isOver = await Future.any(<Future<bool>>[
        over.then((_) => true),
        Future<bool>.delayed(const Duration(seconds: 15), () => false),
      ]);
      expect(isOver, isTrue, reason: 'the app hears nothing after Stop');
      expect(last!.stage, ScanStage.cancelled);
    });
  });

  // `Gallery.contentKey` in Gallery.kt catches IOException and
  // SecurityException. The phone's gallery can also answer with
  // SQLiteFullException, IllegalStateException and others.
  group('a file that cannot be compared, with an unusual error', () {
    test('is not the end of a search for images', () async {
      silenceReports();
      final phone = greetings(12, twice: true);
      phone.beforeHashing = (id) async {
        if (id == 7) throw PlatformException(code: 'IllegalStateException');
      };
      final engine = phone.engine();
      // Once more, because a new search asks for the same file again.
      for (var turn = 0; turn < 2; turn++) {
        final last = await engine.scan().last;
        expect(last.stage, ScanStage.done, reason: 'search ${turn + 1}');
      }
    });

    test('is not the end of a search for videos', () async {
      silenceReports();
      final phone = greetings(12, isVideo: true, twice: true);
      phone.videos.beforeComparing = (id) async {
        if (id == 7) throw PlatformException(code: 'IllegalStateException');
      };
      final engine = phone.engine();
      for (var turn = 0; turn < 2; turn++) {
        final last = await engine.scanVideos().last;
        expect(last.stage, ScanStage.done, reason: 'search ${turn + 1}');
      }
    });
  });
}
