import 'dart:async';

import 'package:contracts/contracts.dart';

import '../guards/safety_facts.dart';
import '../rules/decision_rules.dart';
import '../scan/staged_scan.dart';
import 'own_photos.dart';

/// Opens a few of the person's own photos and picks one to show. It writes
/// nothing down.
final class OwnPhotoFinder {
  OwnPhotoFinder(this._images, this._rules, {required this.openFor});

  final ImageSource _images;
  final DecisionRules _rules;

  /// The most photos to open for one answer.
  static const int most = 12;

  /// How long photos are opened. After that, one that was opened is chosen.
  final Duration openFor;

  // For the trial only.
  static int lanes = 1;
  static bool rests = true;

  /// Nobody waits for the answer any more.
  bool _isOver = false;

  /// Without people, and known to be no paper.
  MediaItem? _ready;

  /// Ends the search, and gives what is ready until now.
  MediaItem? stop() {
    _isOver = true;
    return _ready;
  }

  /// The first of [photos] that shows people, or else one that shows none.
  /// Null when each of them is gone, may be a paper, or has no camera's details.
  Future<MediaItem?> find(List<CameraPhoto> photos) async {
    final withPeople = Completer<MediaItem?>();
    final checks = <Future<MediaItem?>>[];
    final others = <Future<void> Function()>[];
    Future<void>? checkingOthers;
    var next = 0;
    var isOpening = true;

    // Reading takes long on a slow phone, so it begins with the first photo.
    Future<void> checkOthers() async {
      while (!_isOver && _ready == null && others.isNotEmpty) {
        await others.removeAt(0)();
      }
    }

    Future<void> lane() async {
      while (isOpening && !_isOver && next < photos.length) {
        final item = photos[next++].item;
        final work = Stopwatch()..start();
        final opened = await _images.open(item.id);
        // The person is looking through a shelf, and a search may be running.
        // Both get the phone for as long as this photo has taken.
        if (rests && next < photos.length && isOpening && !_isOver) {
          await Future<void>.delayed(work.elapsed);
        }
        if (opened == null) continue;
        final safety = SafetyFacts.fromPhone(opened.row, keptByPerson: false);
        if (!_isFromCamera(item, opened, safety)) continue;
        if (!safety.hasPeople) {
          others.add(() async {
            if (await _isNoPaper(item, opened, safety)) _ready ??= item;
          });
          checkingOthers ??= checkOthers().whenComplete(
            () => checkingOthers = null,
          )..ignore();
          continue;
        }
        // The next one is opened meanwhile, or words that take too long would
        // hold up all the others.
        final check = _isNoPaper(item, opened, safety).then((isNone) {
          if (!isNone) return null;
          isOpening = false;
          if (!withPeople.isCompleted) withPeople.complete(item);
          return item;
        });
        // `ignore` stays silent about an error here, and `await` still sees it.
        checks.add(check..ignore());
      }
    }

    final all = Future.wait(<Future<void>>[
      for (var i = 0; i < lanes; i++) lane(),
    ]);
    // One with people is the answer at once. Otherwise all are opened first.
    final found = await Future.any(<Future<MediaItem?>>[
      withPeople.future,
      all.then((_) => null),
    ]).timeout(openFor, onTimeout: () => null);
    isOpening = false;
    if (found != null) return found;
    // The time was up while the words on one with people were being read.
    for (final check in List.of(checks)) {
      if (await check case final item?) return item;
    }

    await checkingOthers;
    await checkOthers();
    return _ready;
  }

  /// Chat apps take the camera's details out of what they send, so without them
  /// a photo may be someone else's. When an iPhone has the original only in
  /// iCloud they are not known, and the kind of photo has to be enough.
  static bool _isFromCamera(
    MediaItem item,
    OpenedImage opened,
    SafetyFacts safety,
  ) => opened.fileWasRead
      ? safety.hasCameraDetails == true
      : item.source == MediaSource.camera;

  Future<bool> _isNoPaper(
    MediaItem item,
    OpenedImage opened,
    SafetyFacts safety,
  ) async {
    if (opened.seesUnreadWriting || !_rules.looksLikeNoPaper(safety.look)) {
      return false;
    }
    if (opened.text case final text?) return _rules.saysNoPaper(item, text);
    final words = await _images.words(item.id);
    // It could not be read, or not all of it, so nobody knows.
    return words != null &&
        !words.seesUnread &&
        _rules.saysNoPaper(item, words.text);
  }
}
