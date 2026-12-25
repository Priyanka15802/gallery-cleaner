import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;

import '../gallery/gallery_reader.dart';
import '../guards/safety_facts.dart';
import '../guards/safety_messages.g.dart';
import '../repeats/find_repeats.dart';
import '../repeats/image_fingerprint.dart';
import 'pace.dart';
import 'scan_store.dart';
import 'scan_times.dart';
import 'without_values.dart';

/// What the scan asks the phone about one image. Null when the image is gone or
/// cannot be opened.
abstract interface class ImageSource {
  /// Equal only for files with equal bytes.
  Future<String?> contentKey(String id);

  Future<OpenedImage?> open(String id);

  /// All the words on the image, empty when there are none. The scan asks only
  /// when [open] did not say them and they can change something.
  Future<String?> words(String id);

  /// A slower, more careful search for people than the one in [open]. The scan
  /// asks only about images that are about to be ticked.
  Future<CloserLook?> lookCloser(String id);

  /// JPEG or PNG.
  Future<Uint8List?> thumbnail(String id, int size);
}

/// One image after the phone has looked at it.
final class OpenedImage {
  const OpenedImage({
    required this.row,
    this.text,
    this.hasUnreadWords = false,
    this.fileWasRead = true,
    this.bytes,
    this.contentKey,
  });

  final SafetyRow row;

  /// All the words on the image, empty when there are none. Null when reading
  /// them is a step of its own.
  final String? text;

  /// There may be writing that could not be read, such as Hindi on an iPhone.
  final bool hasUnreadWords;

  /// False when only a smaller copy is on the phone. Whether a camera took it
  /// is then not known.
  final bool fileWasRead;

  /// Known only now, when the list did not say it.
  final int? bytes;
  final String? contentKey;
}

/// One run through the gallery: list, then copies, then open every image.
///
/// Everything is saved as it goes. A new run lists the gallery again, which is
/// quick and finds what is new, and then opens only the images that no earlier
/// run has finished.
final class StagedScan {
  StagedScan({
    required this.gallery,
    required this.images,
    required this.canRead,
    required this.times,
    required this.pace,
  });

  final Gallery gallery;
  final ImageSource images;

  /// Whether the person still lets us see their photos.
  final Future<bool> Function() canRead;

  final ScanTimes times;

  /// Spares a phone that is warm or nearly empty.
  final PaceKeeper pace;

  /// Saved together. Closing the app loses at most this many images' work.
  static const int batchSize = 8;

  /// Saved earlier than that on a slow phone, so that the shelves keep growing.
  static const Duration _longestWait = Duration(seconds: 2);

  /// Images that are open at the same time, while the phone is cool.
  static const int _lanes = 2;

  /// As many as the phone's side of the bridge works on.
  static const int _filesAtOnce = 4;

  bool _stopped = false;

  /// Ends the run as soon as the images that are open now are done.
  void stop() {
    _stopped = true;
    pace.stop();
  }

  /// Ends with [ScanStage.failed] when something goes wrong, also in [open].
  /// What was saved before stays.
  Stream<ScanProgress> run(
    Future<ScanStore> Function() open, {
    required bool fresh,
  }) async* {
    ScanStore? opened;
    try {
      final store = opened = await open();
      if (fresh && !_stopped) await store.forgetResults();
      yield await store.progress(ScanStage.listing);

      final listing = await store.nextListing();
      if (!_stopped) {
        await for (final page in gallery.pages()) {
          if (_stopped) break;
          await times.measure(
            ScanPart.list,
            () => store.addListed(page, listing),
          );
          yield await store.progress(ScanStage.listing);
        }
      }
      if (!_stopped) await store.removeUnlisted(listing);

      if (!_stopped) {
        yield await store.progress(ScanStage.copies);
        await _findCopies(store);
      }

      if (!_stopped) await store.finishEqualFiles();
      // Images that were read before an update of the app.
      yield* _lookAgain(store);
      final unread = _stopped ? const <String>[] : await store.unread();
      await for (final left in _read(store, unread)) {
        // Images that could not be opened count as done for this run.
        final now = await store.progress(ScanStage.reading);
        yield _stopped
            ? now
            : _withDone(now, now.total - left, rest: pace.latest.rest);
      }
      // Copies that were resized or compressed again show only now that every
      // image has been opened.
      if (!_stopped && unread.isNotEmpty) await _findCopies(store);
      yield* _lookAgain(store);

      final end = await store.progress(
        _stopped ? ScanStage.cancelled : ScanStage.done,
      );
      yield _stopped ? end : _withDone(end, end.total);
    } catch (error, stack) {
      // Erasing the app's data closes the store under a run that was stopped.
      if (!_stopped) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: withoutValues(error),
            stack: stack,
            library: 'engine',
            context: ErrorDescription('while scanning the gallery'),
          ),
        );
        await _giveBackTries(opened, error);
      }
      yield _nothing(_stopped ? ScanStage.cancelled : ScanStage.failed);
    } finally {
      _stopped = true;
    }
  }

  /// A full phone or a lost permission says nothing about the images that were
  /// open. Without this, a few such scans would leave them out for good.
  Future<void> _giveBackTries(ScanStore? store, Object error) async {
    try {
      if (error is DatabaseException || !await canRead()) {
        await store?.giveBackTries();
      }
    } catch (_) {
      // Still no room. The store does it before the next scan.
    }
  }

  static ScanProgress _nothing(ScanStage stage) => ScanProgress(
    stage: stage,
    done: 0,
    total: 0,
    foundCount: 0,
    foundBytes: 0,
  );

  static ScanProgress _withDone(ScanProgress p, int done, {ScanRest? rest}) =>
      ScanProgress(
        stage: p.stage,
        done: done,
        total: p.total,
        foundCount: p.foundCount,
        foundBytes: p.foundBytes,
        rest: rest,
      );

  Future<void> _findCopies(ScanStore store) async {
    final known = await store.comparable();
    final sizes = <int, int>{};
    for (final MediaItem(:bytes) in known.keys) {
      sizes[bytes] = (sizes[bytes] ?? 0) + 1;
    }
    // The first shelf waits for these, so several files are read at once.
    final missing = <String>[
      for (final MapEntry(key: item, value: key) in known.entries)
        if (key == null && item.bytes > 0 && sizes[item.bytes]! > 1) item.id,
    ];
    final found = <String, String>{};
    final unsaved = <String, String>{};
    var next = 0;
    Future<void> lane() async {
      while (next < missing.length && !_stopped) {
        final id = missing[next++];
        final key = await times.measure(
          ScanPart.files,
          () => images.contentKey(id),
        );
        if (key == null) continue;
        found[id] = unsaved[id] = key;
        if (unsaved.length < 50) continue;
        final keys = Map.of(unsaved);
        unsaved.clear();
        await store.saveContentKeys(keys);
      }
    }

    await Future.wait(<Future<void>>[
      for (var i = 0; i < _filesAtOnce; i++) lane(),
    ]);
    if (unsaved.isNotEmpty) await store.saveContentKeys(unsaved);
    if (_stopped) return;
    final exact = await groupExactCopies(
      known.keys,
      contentKey: (item) async => known[item] ?? found[item.id],
    );
    if (_stopped) return;
    await times.measure(ScanPart.copies, () async {
      final similar = await _similarInBackground(await store.hashes());
      final prints = await store.fingerprints(similar);
      final places = await _joinInBackground(exact, prints);
      if (_stopped) return;
      await store.saveCopies(places, isStopped: () => _stopped);
    });
  }

  /// Opens these images in this order, [_lanes] at once or fewer when [pace]
  /// says so, and saves the results as they come. After each save, and from time
  /// to time while it rests, it says how many are left.
  Stream<int> _read(ScanStore store, List<String> ids) async* {
    if (ids.isEmpty) return;
    final open = <Future<void>>{};
    final ready = <ImageReading>[];
    // Unread when the list was made, but an equal file has been opened since.
    final known = <String>{};
    var next = 0;
    var announced = 0;
    // Null before the first save. The first image is shown at once.
    Stopwatch? sinceSave;

    void start(String id) {
      late final Future<void> one;
      one = _open(store, id)
          .then<void>((reading) {
            if (reading != null) ready.add(reading);
          })
          .whenComplete(() => open.remove(one));
      open.add(one);
    }

    Future<void> save({required bool isLast}) async {
      final readings = List.of(ready);
      ready.clear();
      final notTried = isLast ? ids.sublist(next, announced) : <String>[];
      if (isLast) announced = next;
      known.addAll(
        await times.measure(
          ScanPart.save,
          () => store.saveReadings(readings, notTried: notTried),
        ),
      );
    }

    try {
      while (true) {
        final now = await pace.now();
        final lanes = now.lanes(_lanes);
        while (open.length < lanes && next < ids.length && !_stopped) {
          if (next == announced) {
            final end = min(ids.length, next + batchSize);
            await store.startReading(ids.sublist(next, end));
            announced = end;
          } else if (known.remove(ids[next])) {
            next++;
          } else {
            start(ids[next++]);
          }
        }
        final work = Stopwatch()..start();
        if (open.isNotEmpty) await Future.any(open);
        if (now == Pace.gentle) await pace.pause(work.elapsed);
        // Closing the app would also lose the images that are open now.
        final isFull = ready.length + open.length >= batchSize;
        final isLate = sinceSave == null || sinceSave.elapsed > _longestWait;
        if (open.isNotEmpty && !isFull && !(isLate && ready.isNotEmpty)) {
          continue;
        }
        // A phone may close the app while it rests, and that must not count as a
        // failed try of the images that were to come next.
        final isResting = lanes == 0 && open.isEmpty;
        await save(isLast: _stopped || isResting);
        sinceSave = Stopwatch()..start();
        yield ids.length - next + open.length + ready.length - known.length;
        if (open.isEmpty && (_stopped || next == ids.length)) break;
        while (isResting && !_stopped && (await pace.now()).isRest) {
          await times.measure(ScanPart.rest, () => pace.pause());
          // Lets a listener leave, and shows the app that the search is alive.
          yield ids.length - next;
        }
      }
    } finally {
      // The listener has left, or an image has ended the scan. Keep what the
      // others have given.
      if (open.isNotEmpty || ready.isNotEmpty || announced > next) {
        try {
          await Future.wait(open.map((one) => one.catchError((_) {})));
          await save(isLast: true);
        } catch (_) {
          // The app's data is being erased. The scan has ended either way.
        }
      }
    }
  }

  /// Gives every image a second look that only waits for this to be ticked.
  /// Most had theirs when they were opened. Here come the changed copies, and
  /// those from before an update.
  Stream<ScanProgress> _lookAgain(ScanStore store) async* {
    final ids = _stopped ? const <String>[] : await store.waiting();
    final settled = <String>{};
    for (var from = 0; from < ids.length && !_stopped; from += batchSize) {
      final part = ids
          .skip(from)
          .take(batchSize)
          .where((id) => !settled.contains(id))
          .toList();
      if (part.isEmpty) continue;
      var now = await pace.now();
      while (now.isRest && !_stopped) {
        await times.measure(ScanPart.rest, () => pace.pause());
        final resting = await store.progress(ScanStage.reading);
        yield _withDone(resting, resting.done, rest: now.rest);
        now = await pace.now();
      }
      if (_stopped) break;
      await store.startReading(part);
      final looks = <String, CloserLook>{};
      var next = 0;
      Future<void> lane() async {
        while (next < part.length && !_stopped) {
          final id = part[next++];
          final work = Stopwatch()..start();
          final look = await _lookCloser(id);
          if (look != null) looks[id] = look;
          if (now == Pace.gentle) await pace.pause(work.elapsed);
        }
      }

      await Future.wait(<Future<void>>[
        for (var i = 0; i < now.lanes(_lanes); i++) lane(),
      ]);
      settled.addAll(
        await store.saveLooks(looks, notTried: part.sublist(next)),
      );
      yield await store.progress(ScanStage.reading);
    }
  }

  /// Null when it did not work. The image then stays without a tick, and the
  /// next scan tries again.
  Future<CloserLook?> _lookCloser(String id) async {
    try {
      return await times.measure(ScanPart.closer, () => images.lookCloser(id));
    } on PlatformException catch (error) {
      if (error.code == 'channel-error' || !await canRead()) rethrow;
      return null;
    }
  }

  Future<ImageReading?> _open(ScanStore store, String id) async {
    try {
      final opened = await times.measure(ScanPart.look, () => images.open(id));
      if (opened == null) return null;
      final (safety, fingerprint) = await times.measure(
        ScanPart.measure,
        () => _measureInBackground(opened),
      );
      var text = opened.text;
      // Reading takes far longer than everything else.
      if (text == null && !safety.isSafeWithoutWords) {
        text = await times.measure(ScanPart.words, () => images.words(id));
        if (text == null) return null;
      }
      final reading = ImageReading(
        id: id,
        text: text,
        safety: safety,
        isFavourite: opened.row.isFavourite,
        fingerprint: fingerprint,
        bytes: opened.bytes,
        contentKey: opened.contentKey,
      );
      if (!await store.needsSecondLook(reading)) return reading;
      final look = await _lookCloser(id);
      return look == null ? reading : reading.after(look);
    } on PlatformException catch (error) {
      // One bad image must not end the scan. Losing the permission, or nobody
      // answering at the other end, must.
      if (error.code == 'channel-error' || !await canRead()) rethrow;
      return null;
    }
  }
}

// These run away from the screen's own thread, so that it stays smooth. They
// stand outside the class, so that nothing else is sent along.

Future<(SafetyFacts, ImageFingerprint?)> _measureInBackground(
  OpenedImage opened,
) => Isolate.run(() {
  final row = opened.row;
  final facts = SafetyFacts.fromPhone(row, keptByPerson: false);
  return (
    // Without the favourite: the store adds that itself, because it can
    // change at any time.
    SafetyFacts(
      hasCameraDetails: opened.fileWasRead ? facts.hasCameraDetails : null,
      hasUnreadWords: opened.hasUnreadWords,
      faces: facts.faces,
      look: facts.look,
    ),
    ImageFingerprint.fromRgba(
      row.previewRgba,
      width: row.previewWidth,
      height: row.previewHeight,
    ),
  );
});

Future<List<String>> _similarInBackground(Map<String, int> hashes) =>
    Isolate.run(() => idsWithSimilarHash(hashes));

Future<Map<String, CopyPlace>> _joinInBackground(
  List<RepeatGroup> exact,
  Map<String, ImageFingerprint> prints,
) => Isolate.run(() {
  final ofBest = <String, ImageFingerprint>{
    for (final group in exact)
      // Equal files look the same, so any copy that has been opened will do.
      group.best.id: ?<MediaItem>[
        group.best,
        ...group.exactCopies,
      ].map((item) => prints[item.id]).nonNulls.firstOrNull,
  };
  return <String, CopyPlace>{
    for (final group in joinNearCopies(exact, ofBest))
      if (group.exactCopies.isNotEmpty || group.nearCopies.isNotEmpty) ...{
        group.best.id: (
          group: group.id,
          isBest: true,
          sameBytes: group.exactCopies.isNotEmpty,
        ),
        for (final item in group.exactCopies)
          item.id: (group: group.id, isBest: false, sameBytes: true),
        for (final item in group.nearCopies)
          item.id: (group: group.id, isBest: false, sameBytes: false),
      },
  };
});
