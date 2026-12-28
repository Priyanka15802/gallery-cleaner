// Answers that never come from the phone, and files whose comparison ends in an
// unusual error (findings 1 and 2 of B61 in docs/input/for_track_a.md).
import 'dart:async';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/scan/patience.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';

/// Far longer than the engine waits here, where it counts faster.
const Duration patience = Duration(seconds: 20);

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
    })..patienceStep = const Duration(milliseconds: 20);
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

    test('is opened again after Stop, however often that happens', () async {
      final phone = greetings(12);
      for (var turn = 0; turn < 4; turn++) {
        final isStuck = Completer<void>();
        phone.beforeOpening = (id) async {
          if (id != 7) return;
          isStuck.complete();
          await Completer<void>().future;
        };
        final engine = phone.engine();
        final over = engine.scan().last;
        await isStuck.future;
        await engine.cancelScan();
        expect((await over).stage, ScanStage.cancelled);
      }
      phone.beforeOpening = null;
      expect((await phone.engine().scan().last).foundCount, 12);
    });

    test('does not keep the search from its end in the later steps', () async {
      final phone = greetings(12, twice: true);
      Future<void> never(int id) =>
          id == 7 ? Completer<void>().future : Future<void>.value();
      phone
        ..beforeHashing = never
        ..beforeReading = never
        ..beforeLooking = (id) =>
            id == 9 ? Completer<void>().future : Future<void>.value();
      final last = await phone.engine().scan().last;
      expect(last.stage, ScanStage.done);
      expect(last.done, 12);
      expect(last.foundCount, 10);
    });

    test('does not keep a search for videos from its end', () async {
      final phone = greetings(12, isVideo: true, twice: true);
      phone.videos.beforeComparing = (id) =>
          id == 7 ? Completer<void>().future : Future<void>.value();
      expect((await phone.engine().scanVideos().last).stage, ScanStage.done);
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

  test('losing the permission while comparing still ends the search', () async {
    silenceReports();
    final phone = greetings(12, twice: true);
    phone.beforeHashing = (id) async {
      phone.granted = false;
      throw PlatformException(code: 'IllegalStateException');
    };
    expect((await phone.engine().scan().last).stage, ScanStage.failed);
  });

  test('time in which the phone has frozen the app does not count', () async {
    final patience = Patience(step: const Duration(milliseconds: 20));
    final answer = Completer<String>();
    final waiting = patience.wait(answer.future, 5);
    sleep(const Duration(milliseconds: 500));
    Timer(const Duration(milliseconds: 40), () => answer.complete('there'));
    expect(await waiting, 'there');
    expect(
      patience.wait(Completer<void>().future, 5),
      throwsA(isA<NoAnswer>()),
    );
  });
}
