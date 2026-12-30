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
import '../repeats/seen_greetings.dart';
import '../text/reading_parts.dart';
import 'designed_around.dart';
import 'pace.dart';
import 'patience.dart';
import 'phone_list.dart';
import 'scan_store.dart';
import 'scan_times.dart';
import 'second_reading.dart';
import 'without_values.dart';

/// What the scan asks the phone about one image. Null when the image is gone or
/// cannot be opened.
abstract interface class ImageSource {
  /// Equal only for files with equal bytes.
  Future<String?> contentKey(String id);

  Future<OpenedImage?> open(String id);

  /// All the words on the image, empty when there are none. The scan asks only
  /// when [open] did not say them and they can change something. Only the part
  /// from [top] to [bottom] is read, from 0 to 1 down the image.
  Future<ReadWords?> words(String id, {double top = 0, double bottom = 1});

  /// A slower, more careful search for people than the one in [open]. The scan
  /// asks only about images that are about to be ticked, or offered as an old
  /// screenshot.
  Future<CloserLook?> lookCloser(String id);

  /// JPEG or PNG.
  Future<Uint8List?> thumbnail(String id, int size);
}

/// An [ImageSource] whose models take seconds to load.
abstract interface class LoadsModels {
  /// Loads them without any image of the person's.
  Future<void> warmUp();
}

/// The words on an image, and whether writing was seen that could not be read.
typedef ReadWords = ({String text, bool seesUnread});

/// One image after the phone has looked at it.
final class OpenedImage {
  const OpenedImage({
    required this.row,
    this.text,
    this.hasUnreadWords = false,
    this.seesUnreadWriting = false,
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

  /// Writing was seen and could not be read. Unlike [hasUnreadWords], this is
  /// false for an image on which nobody saw any writing.
  final bool seesUnreadWriting;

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
    required this.patience,
    this.onOpening,
    this.onListed,
    this.readsAgain,
  });

  final Gallery gallery;
  final ImageSource images;

  /// C43: reads the words again, in other ways, for the few images that the
  /// first reading could not decide. Null where there is none.
  final ReadsAgain? readsAgain;

  /// Whether the person still lets us see their photos.
  final Future<bool> Function() canRead;

  final ScanTimes times;

  /// Spares a phone that is warm or nearly empty.
  final PaceKeeper pace;

  /// Keeps one image from holding up all the others.
  final Patience patience;

  /// Hears of every image at the moment when its file is opened.
  final void Function(String id)? onOpening;

  /// Hears of every page of the phone's list as soon as the phone has said it,
  /// before anything is saved.
  final void Function(List<GalleryImage> page)? onListed;

  /// Saved together. Closing the app loses at most this many images' work.
  static const int batchSize = 8;

  /// Saved earlier than that on a slow phone, so that the shelves keep growing.
  static const Duration _longestWait = Duration(seconds: 2);

  /// Images that are open at the same time, while the phone is cool.
  static const int _lanes = 2;

  /// As many as the phone's side of the bridge works on.
  static const int _filesAtOnce = 4;

  bool _stopped = false;

  /// The first image is on its shelf, or there is none to wait for. What only a
  /// later step needs takes its share of a slow phone from here on.
  final Completer<void> _begun = Completer<void>();

  /// An image has been opened and saved in this run.
  bool _hasShown = false;

  void _hasBegun() {
    if (!_begun.isCompleted) _begun.complete();
  }

  /// No earlier run has opened an image. Copies then go to their shelf as soon as
  /// some are certain. None has a tick there before all are known, because none
  /// has had its second look.
  bool _isFirst = false;

  /// Copies have come to their shelf while images are being opened.
  Completer<void> _news = Completer<void>();

  /// The reading has ended with an error or without a listener, so nobody needs
  /// the list or the comparison that runs beside it.
  bool _leftAlone = false;

  bool get _isOver => _stopped || _leftAlone;

  /// Completes when [_isOver].
  final Completer<void> _over = Completer<void>();

  void _isOverNow() {
    if (!_over.isCompleted) _over.complete();
  }

  /// How many images the phone has listed so far in this run.
  int _heard = 0;

  void _hasNews() {
    if (!_news.isCompleted) _news.complete();
  }

  /// While the list is read, the number of images grows with every page that
  /// the phone says, and not only once it is saved.
  Future<ScanProgress> _whileListing(ScanStore store) async {
    final now = await store.progress(ScanStage.listing);
    return ScanProgress(
      stage: now.stage,
      done: now.done,
      total: max(now.total, _heard),
      foundCount: now.foundCount,
      foundBytes: now.foundBytes,
    );
  }

  /// The phone's list, read ahead. It does not wait for our notes.
  PhoneList _askForList(Future<ScanStore> store) => PhoneList(
    gallery.pages(known: (ids) async => (await store).known(ids)),
    times: times,
    over: _over.future,
    onPage: (page) {
      if (_isOver) return;
      _heard += page.length;
      onListed?.call(page);
      _hasNews();
    },
  );

  /// Could not be opened, and not tried again in this run.
  final Set<String> _failed = <String>{};

  /// Still open some seconds after [stop]. That is not their fault, so the next
  /// run opens them as if nothing had happened.
  final Set<String> _letGo = <String>{};

  final SeenGreetings _seen = SeenGreetings();

  /// Ends the run as soon as the images that are open now are done, or after a
  /// few seconds.
  void stop() {
    _stopped = true;
    _isOverNow();
    _hasBegun();
    patience.stop();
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
      yield _nothing(ScanStage.listing);
      // Our notes can take many seconds on a slow phone: after an update, or
      // while a search without the app lets go of them. The list goes ahead.
      var isOpen = false;
      final opening = times.measure(ScanPart.ready, () async {
        final store = opened = await open();
        if (fresh && !_stopped) await store.forgetResults();
        return store;
      });
      final whenOpen = opening
          .then<void>((_) {}, onError: (_) {})
          .whenComplete(() => isOpen = true);
      final list = _stopped ? null : _askForList(opening);
      while (!isOpen) {
        await Future.any(<Future<void>>[whenOpen, _news.future]);
        if (!_news.isCompleted) continue;
        _news = Completer<void>();
        if (!isOpen) yield _nothing(ScanStage.listing, total: _heard);
      }
      final store = await opening;
      _isFirst = !await store.hasOpened();
      yield await _whileListing(store);

      // Images that were read before an update of the app, from our notes.
      Stopwatch? sinceTold;
      while (!_stopped && await store.judgeMore()) {
        if (sinceTold != null && sinceTold.elapsed < _tellEvery) continue;
        yield await _whileListing(store);
        sinceTold = Stopwatch()..start();
      }

      final listing = await store.nextListing();
      if (!_stopped) {
        await for (final now in _readWhileListing(store, listing, list!)) {
          yield now;
        }
      }
      // Files of equal size are being compared since the list was complete.
      if (_stopped) {
        await _comparing?.done;
      } else {
        yield await store.progress(ScanStage.copies);
        // Not `yield*`: it would hand an error to the listener, past the
        // `catch` below.
        await for (final now in _readWhileComparing(store)) {
          yield now;
        }
      }

      if (!_stopped) await store.finishEqualFiles();
      // Images that were read before an update of the app.
      await for (final now in _lookAgain(store)) {
        yield now;
      }
      final unread = _stopped
          ? ToOpen.nothing
          : (await store.unread()).where((id) => !_failed.contains(id));
      await for (final left in _read(store, unread)) {
        // Images that could not be opened count as done for this run.
        final now = await store.progress(ScanStage.reading);
        yield _stopped
            ? now
            : _withDone(now, now.total - left, rest: pace.latest.rest);
      }
      // Copies that were resized or compressed again show only now that every
      // image has been opened.
      if (!_stopped && (!unread.isEmpty || _hasReadEarly)) {
        await _findCopies(store, await store.comparable());
      }
      await for (final now in _lookAgain(store)) {
        yield now;
      }

      if (!_stopped) {
        await store.letPostersGo();
        await store.noteFinished();
      }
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
      _isOverNow();
    }
  }

  /// Judging again tells the listener at most this often.
  static const Duration _tellEvery = Duration(milliseconds: 300);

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

  static ScanProgress _nothing(ScanStage stage, {int total = 0}) =>
      ScanProgress(
        stage: stage,
        done: 0,
        total: total,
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

  /// What the phone says about one image. Null when it does not answer.
  Future<T?> _ask<T>(String id, Future<T?> question, int steps) async {
    try {
      return await patience.wait(question, steps);
    } on NoAnswer {
      if (_stopped) _letGo.add(id);
      return null;
    }
  }

  /// One bad image must not end the scan. Losing the permission, or nobody
  /// answering at the other end, must.
  Future<bool> _endsScan(PlatformException error) async =>
      error.code == 'channel-error' || !await canRead();

  bool _hasReadEarly = false;

  /// Parts of the list that are saved.
  int _saved = 0;

  /// Saves the phone's list part by part.
  Future<void> _list(ScanStore store, int listing, PhoneList first) async {
    // An empty list would wipe out what earlier searches have found, so then
    // it takes a second one to be believed.
    var isEmpty = true;
    for (var turn = 0; turn < 2 && isEmpty && !_isOver; turn++) {
      if (turn > 0 && !await store.hasImages()) break;
      final list = turn == 0 ? first : _askForList(Future.value(store));
      while (true) {
        final part = await list.next();
        if (part.isEmpty || _isOver) break;
        isEmpty = false;
        await times.measure(
          ScanPart.list,
          () => store.addListed(part, listing),
        );
        _saved++;
        _hasNews();
      }
    }
  }

  /// The list of a large gallery takes a slow phone many seconds. Meanwhile this
  /// opens images from what is listed, so that the first shelf need not wait
  /// for the last one. None of them is ticked before the list is complete and
  /// its copies are known, because none gets its second look here.
  Stream<ScanProgress> _readWhileListing(
    ScanStore store,
    int listing,
    PhoneList ahead,
  ) async* {
    var isListed = false;
    (Object, StackTrace)? problem;
    final list = _list(store, listing, ahead)
        .then<void>((_) async {
          if (!_isOver) await store.removeUnlisted(listing);
          // At once, and not only when the images that are open now are done.
          if (!_isOver) _comparing = await _startComparing(store);
        })
        .onError<Object>((e, s) => problem = (e, s))
        .whenComplete(() {
          isListed = true;
          // So that the first tick need not wait for the images that are
          // open now.
          _hasNews();
        });
    var isRead = false;
    try {
      // How much was saved when images were last looked for.
      var looked = 0;
      while (!isListed && !_stopped) {
        // When all of the first parts are read, the next ones may be there.
        if (_saved == looked) {
          await Future.any(<Future<void>>[list, _news.future]);
        }
        if (_news.isCompleted) {
          _news = Completer<void>();
          yield await _whileListing(store);
        }
        if (isListed || _stopped || _saved == looked) continue;
        looked = _saved;
        final uncompared = _uncompared(await store.comparable()).toSet();
        final first = (await store.unread()).where(
          (id) => !uncompared.contains(id) && !_failed.contains(id),
        );
        final reading = _read(
          store,
          first.withoutDoubtful,
          isOver: () => isListed,
          mayLook: false,
        );
        await for (final _ in reading) {
          _hasReadEarly = true;
          yield await _whileListing(store);
        }
      }
      if (_news.isCompleted) _news = Completer<void>();
      isRead = true;
    } finally {
      _leftAlone = !isRead;
      if (_leftAlone) _isOverNow();
      await list;
      if (_isOver) {
        _hasBegun();
        await _comparing?.done;
      }
    }
    if (problem case (final error, final stack)?) {
      Error.throwWithStackTrace(error, stack);
    }
  }

  _Comparing? _comparing;

  Future<_Comparing> _startComparing(ScanStore store) async {
    final known = await store.comparable();
    return _Comparing(_uncompared(known).toSet(), _findCopies(store, known));
  }

  /// Comparing files of equal size takes seconds on a large gallery. Meanwhile
  /// this opens images that have no such file, so that the first ones are on
  /// their shelves soon.
  Stream<ScanProgress> _readWhileComparing(ScanStore store) async* {
    final comparing = _comparing ??= await _startComparing(store);
    final uncompared = comparing.uncompared;
    // Whether one of these may be ticked is known only with its copies.
    _toLook.removeWhere(uncompared.contains);
    var isRead = false;
    try {
      if (uncompared.isNotEmpty) {
        final others = (await store.unread()).where(
          (id) => !uncompared.contains(id),
        );
        await for (final _ in _read(
          store,
          others,
          isOver: () => comparing.isOver,
        )) {
          _hasReadEarly = true;
          final now = await store.progress(ScanStage.reading);
          yield _withDone(now, now.done, rest: pace.latest.rest);
        }
      }
      _hasBegun();
      while (!comparing.isOver) {
        await Future.any(<Future<void>>[comparing.done, _news.future]);
        if (!_news.isCompleted) continue;
        _news = Completer<void>();
        yield await store.progress(ScanStage.copies);
      }
      isRead = true;
    } finally {
      _leftAlone = !isRead;
      _hasBegun();
      await comparing.done;
    }
    if (comparing.problem case (final error, final stack)?) {
      Error.throwWithStackTrace(error, stack);
    }
  }

  /// Files that share their size with another one and have no content key yet.
  static List<String> _uncompared(Map<MediaItem, String?> known) => <String>[
    for (final sameSize in _bySize(known))
      for (final item in sameSize)
        if (known[item] == null) item.id,
  ];

  /// Those that share their size with another one, the newest first.
  static List<List<MediaItem>> _bySize(Map<MediaItem, String?> known) {
    final items = known.keys.where((item) => item.bytes > 0).toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    final bySize = <int, List<MediaItem>>{};
    for (final item in items) {
      (bySize[item.bytes] ??= <MediaItem>[]).add(item);
    }
    return bySize.values.where((same) => same.length > 1).toList();
  }

  Future<void> _findCopies(
    ScanStore store,
    Map<MediaItem, String?> known,
  ) async {
    final bySize = _bySize(known);
    final missing = <MediaItem>[
      for (final sameSize in bySize)
        for (final item in sameSize)
          if (known[item] == null) item,
    ];
    final found = <String, String>{};
    final unsaved = <String, String>{};
    Future<void> saveKeys() async {
      if (unsaved.isEmpty) return;
      final keys = Map.of(unsaved);
      unsaved.clear();
      await store.saveContentKeys(keys);
    }

    final left = <int, int>{for (final item in missing) item.bytes: 0};
    for (final item in missing) {
      left[item.bytes] = left[item.bytes]! + 1;
    }
    final mates = <int, List<MediaItem>>{
      for (final sameSize in bySize) sameSize.first.bytes: sameSize,
    };
    final certain = <RepeatGroup>[];
    var isShowing = false;
    // Null before the first copies are shown.
    Stopwatch? sinceShown;
    Future<void> show(int bytes) async {
      certain.addAll(
        (await groupExactCopies(
          mates[bytes]!,
          contentKey: (item) async => known[item] ?? found[item.id],
        )).where((group) => group.exactCopies.isNotEmpty),
      );
      final isDue = sinceShown == null || sinceShown!.elapsed > _longestWait;
      if (certain.isEmpty || isShowing || !isDue) return;
      isShowing = true;
      try {
        final places = _placesOf(certain);
        certain.clear();
        await saveKeys();
        await store.saveCopies(
          places,
          areAll: false,
          isStopped: () => _stopped,
        );
        sinceShown = Stopwatch()..start();
        _hasNews();
      } finally {
        isShowing = false;
      }
    }

    var next = 0;
    Future<void> lane({required bool isExtra}) async {
      if (isExtra) await _begun.future;
      while (next < missing.length && !_isOver) {
        final MediaItem(:id, :bytes) = missing[next++];
        final key = await _contentKey(id, bytes);
        if (key != null) found[id] = unsaved[id] = key;
        if (unsaved.length >= 50) await saveKeys();
        left[bytes] = left[bytes]! - 1;
        if (_isFirst && left[bytes] == 0) await show(bytes);
      }
    }

    await Future.wait(<Future<void>>[
      for (var i = 0; i < _filesAtOnce; i++) lane(isExtra: i > 0),
    ]);
    await saveKeys();
    if (_isOver) return;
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

  /// Null when the file could not be read. It then counts as no copy, and the
  /// next scan asks again.
  Future<String?> _contentKey(String id, int bytes) async {
    onOpening?.call(id);
    try {
      return await times.measure(
        ScanPart.files,
        () => _ask(id, images.contentKey(id), Patience.toCompare(bytes)),
      );
    } on PlatformException catch (error) {
      if (await _endsScan(error)) rethrow;
      return null;
    }
  }

  /// Opens these images in this order, [_lanes] at once or fewer when [pace]
  /// says so, the doubtful ones alone, and saves the results as they come. After each save, and from time
  /// to time while it rests, it says how many are left. When [isOver] says so,
  /// it ends early, as after [stop].
  Stream<int> _read(
    ScanStore store,
    ToOpen images, {
    bool Function()? isOver,
    bool mayLook = true,
  }) async* {
    if (images.isEmpty) return;
    final sure = images.sure.length;
    final ids = <String>[...images.sure, ...images.doubtful];
    bool isEnding() => _stopped || (isOver?.call() ?? false);
    final open = <Future<void>>{};
    final ready = <ImageReading>[];
    final spared = <String>[];
    // Still to come and unread when the list was made, but an equal file has been
    // opened since.
    final known = <String>{};
    final places = <String, int>{
      for (final (place, id) in ids.indexed) id: place,
    };
    var next = 0;
    var announced = 0;
    // Null before the first save. The first image is shown at once.
    Stopwatch? sinceSave;

    void start(String id) {
      late final Future<void> one;
      one = _open(store, id, looksLater: !mayLook || !_hasShown)
          .then<void>((reading) {
            if (reading != null) {
              ready.add(reading);
            } else if (_letGo.contains(id)) {
              spared.add(id);
            } else {
              _failed.add(id);
            }
          })
          .whenComplete(() => open.remove(one));
      open.add(one);
    }

    // The phone does only one of these at a time, so the other lane goes on
    // opening images.
    var isLooking = false;
    void look(String id) {
      _hasLookedOnce = true;
      isLooking = true;
      late final Future<void> one;
      one = _lookNow(store, id).whenComplete(() {
        isLooking = false;
        open.remove(one);
      });
      open.add(one);
    }

    Future<void> save({required bool isLast}) async {
      final readings = List.of(ready);
      ready.clear();
      final notTried = <String>[
        ...spared,
        if (isLast) ...ids.sublist(next, announced),
      ];
      spared.clear();
      if (isLast) announced = next;
      final equal = await times.measure(
        ScanPart.save,
        () => store.saveReadings(readings, notTried: notTried),
      );
      // Those that were open at the same time are counted already.
      known.addAll(equal.where((id) => (places[id] ?? -1) >= next));
      if (readings.isNotEmpty) _hasShown = true;
      if (readings.isNotEmpty || isLast) _hasBegun();
      for (final reading in readings) {
        if (_owedLooks.containsKey(reading.id)) _toLook.add(reading.id);
      }
    }

    try {
      while (true) {
        final now = await pace.now();
        final lanes = now.lanes(_lanes);
        if (mayLook &&
            !isLooking &&
            open.length < lanes &&
            _toLook.isNotEmpty &&
            !isEnding()) {
          look(_toLook.removeAt(0));
        }
        // The list is complete. The first tick then need not wait for the images
        // that are still open, if this one has no copy that may have to stay.
        if (!mayLook && !_hasLookedOnce && lanes > 0 && _isOverFor(isOver)) {
          for (final id in _toLook) {
            if (!await store.isOnlyOneOfItsSize(id)) continue;
            _toLook.remove(id);
            look(id);
            break;
          }
        }
        while (open.length < lanes && next < ids.length && !isEnding()) {
          final isAlone = next >= sure;
          // Whatever happens to it must not cost the others their work.
          if (isAlone &&
              (open.isNotEmpty || ready.isNotEmpty || _toLook.isNotEmpty)) {
            break;
          }
          if (next == announced) {
            final end = isAlone ? next + 1 : min(sure, next + batchSize);
            await store.startReading(ids.sublist(next, end));
            announced = end;
          } else if (known.remove(ids[next])) {
            next++;
          } else {
            start(ids[next++]);
          }
        }
        final work = Stopwatch()..start();
        if (open.isNotEmpty) {
          await Future.any(<Future<void>>[...open, _news.future]);
        }
        if (_hasLooked) {
          _hasLooked = false;
          _hasNews();
        }
        if (_news.isCompleted) {
          _news = Completer<void>();
          yield ids.length - next + open.length + ready.length - known.length;
        }
        if (now == Pace.gentle) await pace.pause(work.elapsed);
        // Closing the app would also lose the images that are open now.
        final isFull = next >= sure || ready.length + open.length >= batchSize;
        final isLate = sinceSave == null || sinceSave.elapsed > _longestWait;
        if (open.isNotEmpty && !isFull && !(isLate && ready.isNotEmpty)) {
          continue;
        }
        // A phone may close the app while it rests, and that must not count as a
        // failed try of the images that were to come next.
        final isResting = lanes == 0 && open.isEmpty;
        final isLast = isEnding();
        await save(isLast: isLast || isResting);
        sinceSave = Stopwatch()..start();
        yield ids.length - next + open.length + ready.length - known.length;
        final isDone = next == ids.length && (!mayLook || _toLook.isEmpty);
        if (open.isEmpty && (isLast || isDone)) break;
        while (isResting && !isEnding() && (await pace.now()).isRest) {
          await times.measure(ScanPart.rest, () => pace.pause());
          // Lets a listener leave, and shows the app that the search is alive.
          yield ids.length - next;
        }
      }
    } finally {
      // The listener has left, or an image has ended the scan. Keep what the
      // others have given.
      if (open.isNotEmpty ||
          ready.isNotEmpty ||
          announced > next ||
          spared.isNotEmpty) {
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
    final tried = <String>{};
    _toLook.clear();
    while (!_stopped) {
      final images = (await store.waiting()).where(tried.add);
      if (images.isEmpty) return;
      // A changed copy without people may still need a look at the copy that
      // stays, so ask again afterwards.
      yield* _lookAt(store, images);
    }
  }

  Stream<ScanProgress> _lookAt(ScanStore store, ToOpen images) async* {
    final settled = <String>{};
    final parts = <Iterable<String>>[
      for (var from = 0; from < images.sure.length; from += batchSize)
        images.sure.skip(from).take(batchSize),
      for (final id in images.doubtful) <String>[id],
    ];
    for (final ids in parts) {
      if (_stopped) break;
      final part = ids.where((id) => !settled.contains(id)).toList();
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
        await store.saveLooks(
          looks,
          notTried: <String>[
            ...part.take(next).where(_letGo.contains),
            ...part.skip(next),
          ],
        ),
      );
      yield await store.progress(ScanStage.reading);
    }
  }

  /// Opened without their second look, so that the first shelf need not wait for
  /// it. They get it next, and until then they have no tick.
  /// Each with what to do once it has had that look.
  final Map<String, Future<void> Function(CloserLook look)> _owedLooks = {};

  /// Those of them that are saved.
  final List<String> _toLook = <String>[];

  bool _hasLookedOnce = false;

  bool _isOverFor(bool Function()? isOver) =>
      !_stopped && (isOver?.call() ?? false);

  /// One of them may just have got its tick.
  bool _hasLooked = false;

  /// The second look of an image that is on its shelf already. When it does not
  /// work, [_lookAgain] tries once more.
  Future<void> _lookNow(ScanStore store, String id) async {
    await store.startReading(<String>[id]);
    final look = await _lookCloser(id);
    await store.saveLooks(<String, CloserLook>{
      id: ?look,
    }, notTried: _letGo.contains(id) ? <String>[id] : const <String>[]);
    if (look == null) return;
    await _owedLooks.remove(id)?.call(look);
    _hasLooked = true;
  }

  /// Null when it did not work. The image then stays without a tick, and the
  /// next scan tries again.
  Future<CloserLook?> _lookCloser(String id) async {
    try {
      return await times.measure(
        ScanPart.closer,
        () => _ask(id, images.lookCloser(id), Patience.toLookCloser),
      );
    } on PlatformException catch (error) {
      if (await _endsScan(error)) rethrow;
      return null;
    }
  }

  /// C43: the words of a second reading, when the store finds that one of them
  /// gives the image a tick (`second_reading.dart`). Otherwise [reading] as it
  /// was, also when the second reading fails.
  /// C48: a poster around somebody, from a chat and not from a camera. Its
  /// faces would keep it safe without words, but what the words say decides
  /// whether it may be shown on Take a look. It is never ticked.
  static Future<bool> _mayBePoster(
    ScanStore store,
    String id,
    SafetyFacts safety,
  ) async =>
      safety.looksDesignedAround &&
      safety.hasCameraDetails != true &&
      await store.isFromChat(id);

  Future<ImageReading> _readAgain(ScanStore store, ImageReading reading) async {
    final again = readsAgain;
    if (again == null ||
        !SecondReading.mayBeWanted(reading.safety, reading.text)) {
      return reading;
    }
    final id = reading.id;
    try {
      final better = await times.measure(
        ScanPart.secondReading,
        () =>
            store.afterSecondReading(reading, <Future<AgainWords?> Function()>[
              for (final read in again.readingsOf(id))
                () => _ask(id, read(), Patience.toOpen),
            ]),
      );
      return better ?? reading;
    } on PlatformException catch (error) {
      if (await _endsScan(error)) rethrow;
      return reading;
    }
  }

  /// Papers first from [cut] up. Mostly that is enough to know what they are.
  /// Null when the image could not be read.
  Future<ReadWords?> _words(
    ScanStore store,
    String id,
    SafetyFacts safety,
    double? cut,
  ) async {
    if (cut == null || !safety.look.isPlainAndLight) {
      return times.measure(
        ScanPart.words,
        () => _ask(id, images.words(id), Patience.toOpen),
      );
    }
    final above = await times.measure(
      ScanPart.paper,
      () => _ask(id, images.words(id, bottom: cut), Patience.toOpen),
    );
    if (above == null || await store.isPaper(id, above.text, safety)) {
      return above;
    }
    final below = await times.measure(
      ScanPart.words,
      () => _ask(id, images.words(id, top: cut), Patience.toOpen),
    );
    return below == null
        ? null
        : (
            text: '${above.text}\n${below.text}',
            seesUnread: above.seesUnread || below.seesUnread,
          );
  }

  Future<ImageReading?> _open(
    ScanStore store,
    String id, {
    required bool looksLater,
  }) async {
    onOpening?.call(id);
    try {
      final opened = await times.measure(
        ScanPart.look,
        () => _ask(id, images.open(id), Patience.toOpen),
      );
      if (opened == null) return null;
      var (:safety, :fingerprint, :preview, :cut) = await times.measure(
        ScanPart.measure,
        () => _measureInBackground(opened),
      );
      var text = opened.text;
      var readings = const <AgainWords>[];
      var isKnown = false;
      // Reading takes far longer than everything else.
      if (text == null &&
          (!safety.isSafeWithoutWords ||
              await _mayBePoster(store, id, safety))) {
        final known = fingerprint == null || safety.hasPeople
            ? null
            : _seen.wordsOn(fingerprint, preview);
        // Only the words. This copy may be larger and show people that could not
        // be seen on the other one, so it gets a careful look of its own.
        if (known != null) {
          times.count(ScanPart.again);
          isKnown = true;
        }
        if (known != null) {
          text = known.text;
          readings = known.readings;
        } else {
          final words = await _words(store, id, safety, cut);
          if (words == null) return null;
          text = words.text;
          if (words.seesUnread) safety = safety.withUnreadWriting();
        }
      }
      var reading = ImageReading(
        id: id,
        text: text,
        safety: safety,
        readings: readings,
        isFavourite: opened.row.isFavourite,
        fingerprint: fingerprint,
        bytes: opened.bytes,
        contentKey: opened.contentKey,
      );
      if (!isKnown) reading = await _readAgain(store, reading);
      if (!await store.needsSecondLook(reading)) return reading;
      Future<void> learn(CloserLook look) async {
        // An answer that came without reading would hide what could not be read.
        if (fingerprint != null &&
            opened.text == null &&
            !isKnown &&
            await store.isTickedGreeting(reading.after(look))) {
          // The words that gave the tick, also when a second reading found them.
          _seen.add(fingerprint, preview, (
            text: reading.text!,
            readings: reading.readings,
          ));
        }
      }

      if (looksLater) {
        _owedLooks[id] = learn;
        return reading;
      }
      final look = await _lookCloser(id);
      if (look == null) return reading;
      await learn(look);
      return reading.after(look);
    } on PlatformException catch (error) {
      if (await _endsScan(error)) rethrow;
      return null;
    }
  }
}

/// A comparison that runs beside the reading.
final class _Comparing {
  _Comparing(this.uncompared, Future<void> work) {
    done = work
        .onError<Object>((e, s) => problem = (e, s))
        .whenComplete(() => isOver = true);
  }

  /// Files that shared their size with another one when it began.
  final Set<String> uncompared;

  /// Never ends with an error. That is in [problem].
  late final Future<void> done;
  bool isOver = false;
  (Object, StackTrace)? problem;
}

// These run away from the screen's own thread, so that it stays smooth. They
// stand outside the class, so that nothing else is sent along.

typedef _Measured = ({
  SafetyFacts safety,
  ImageFingerprint? fingerprint,
  GreyPreview preview,
  double? cut,
});

Future<_Measured> _measureInBackground(OpenedImage opened) => Isolate.run(() {
  final row = opened.row;
  final facts = SafetyFacts.fromPhone(row, keptByPerson: false);
  return (
    // Without the favourite: the store adds that itself, because it can
    // change at any time.
    safety: SafetyFacts(
      hasCameraDetails: opened.fileWasRead ? facts.hasCameraDetails : null,
      hasUnreadWords: opened.hasUnreadWords,
      seesUnreadWriting: opened.seesUnreadWriting,
      faces: facts.faces,
      look: facts.look,
      // Also without a face yet: the careful look may find one later.
      looksDesignedAround: DesignedAround.looksSo(
            row.previewRgba,
            width: row.previewWidth,
            height: row.previewHeight,
          ),
    ),
    fingerprint: ImageFingerprint.fromRgba(
      row.previewRgba,
      width: row.previewWidth,
      height: row.previewHeight,
    ),
    preview: GreyPreview.fromRgba(
      row.previewRgba,
      width: row.previewWidth,
      height: row.previewHeight,
    ),
    cut: placeToCut(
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
  return _placesOf(joinNearCopies(exact, ofBest));
});

Map<String, CopyPlace> _placesOf(List<RepeatGroup> groups) =>
    <String, CopyPlace>{
      for (final group in groups)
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
