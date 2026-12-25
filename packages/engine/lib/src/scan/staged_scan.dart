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
import 'scan_store.dart';

/// What the scan asks the phone about one image. Null when the image is gone or
/// cannot be opened.
abstract interface class ImageSource {
  /// Equal only for files with equal bytes.
  Future<String?> contentKey(String id);

  Future<SafetyRow?> look(String id);

  /// All the words on the image, empty when there are none.
  Future<String?> words(String id);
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
  });

  final GalleryReader gallery;
  final ImageSource images;

  /// Whether the person still lets us see their photos.
  final Future<bool> Function() canRead;

  /// Saved together. Closing the app loses at most this many images' work.
  static const int batchSize = 8;

  /// The phone opens two images at a time.
  static const int _lanes = 2;

  bool _stopped = false;

  /// Ends the run as soon as the images that are open now are done.
  void stop() => _stopped = true;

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
          await store.addListed(page, listing);
          yield await store.progress(ScanStage.listing);
        }
      }
      if (!_stopped) await store.removeUnlisted(listing);

      if (!_stopped) {
        yield await store.progress(ScanStage.copies);
        await _findCopies(store);
      }

      final unread = _stopped ? const <String>[] : await store.unread();
      for (var at = 0; at < unread.length && !_stopped; at += batchSize) {
        await _read(store, unread.skip(at).take(batchSize).toList());
        // Images that could not be opened count as done for this run.
        final left = max(0, unread.length - at - batchSize);
        final now = await store.progress(ScanStage.reading);
        yield _stopped ? now : _withDone(now, now.total - left);
      }
      // Copies that were resized or compressed again show only now that every
      // image has been opened.
      if (!_stopped && unread.isNotEmpty) await _findCopies(store);

      final end = await store.progress(
        _stopped ? ScanStage.cancelled : ScanStage.done,
      );
      yield _stopped ? end : _withDone(end, end.total);
    } catch (error, stack) {
      // Erasing the app's data closes the store under a run that was stopped.
      if (!_stopped) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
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

  static ScanProgress _withDone(ScanProgress p, int done) => ScanProgress(
    stage: p.stage,
    done: done,
    total: p.total,
    foundCount: p.foundCount,
    foundBytes: p.foundBytes,
  );

  Future<void> _findCopies(ScanStore store) async {
    final known = await store.comparable();
    final keys = <String, String>{};
    Future<void> saveKeys() async {
      if (keys.isEmpty) return;
      await store.saveContentKeys(Map.of(keys));
      keys.clear();
    }

    final exact = await groupExactCopies(
      known.keys,
      contentKey: (item) async {
        final saved = known[item];
        if (saved != null || _stopped) return saved;
        final key = await images.contentKey(item.id);
        if (key != null) keys[item.id] = key;
        if (keys.length >= 50) await saveKeys();
        return key;
      },
    );
    await saveKeys();
    if (_stopped) return;
    final similar = await _similarInBackground(await store.hashes());
    final prints = await store.fingerprints(similar);
    final places = await _joinInBackground(exact, prints);
    if (_stopped) return;
    await store.saveCopies(places, isStopped: () => _stopped);
  }

  Future<void> _read(ScanStore store, List<String> ids) async {
    await store.startReading(ids);
    final readings = <ImageReading>[];
    var next = 0;
    Future<void> lane() async {
      while (next < ids.length && !_stopped) {
        final reading = await _open(ids[next++]);
        if (reading != null) readings.add(reading);
      }
    }

    await Future.wait(<Future<void>>[for (var i = 0; i < _lanes; i++) lane()]);
    await store.saveReadings(readings, notTried: ids.sublist(next));
  }

  Future<ImageReading?> _open(String id) async {
    try {
      final (row, text) = await (images.look(id), images.words(id)).wait;
      if (row == null || text == null) return null;
      final (safety, fingerprint) = await _measureInBackground(row);
      return ImageReading(
        id: id,
        text: text,
        safety: safety,
        isFavourite: row.isFavourite,
        fingerprint: fingerprint,
      );
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (error) {
      final cause = error.errors.$1 ?? error.errors.$2!;
      // One bad image must not end the scan. Losing the permission, or nobody
      // answering at the other end, must.
      final isOnlyThisImage =
          cause.error is PlatformException &&
          (cause.error as PlatformException).code != 'channel-error' &&
          await canRead();
      if (isOnlyThisImage) return null;
      Error.throwWithStackTrace(cause.error, cause.stackTrace);
    }
  }
}

// These run away from the screen's own thread, so that it stays smooth. They
// stand outside the class, so that nothing else is sent along.

Future<(SafetyFacts, ImageFingerprint?)> _measureInBackground(SafetyRow row) =>
    Isolate.run(() {
      final facts = SafetyFacts.fromPhone(row, keptByPerson: false);
      return (
        // Without the favourite: the store adds that itself, because it can
        // change at any time.
        SafetyFacts(
          hasCameraDetails: facts.hasCameraDetails,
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
