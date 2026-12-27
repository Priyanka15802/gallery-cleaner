import 'dart:async';

import 'package:contracts/contracts.dart';

import '../guards/safety_facts.dart';
import '../rules/decision_rules.dart';
import '../scan/staged_scan.dart';
import 'own_photos.dart';

/// Opens a few of the person's own photos and picks one to show. It writes
/// nothing down.
final class OwnPhotoFinder {
  OwnPhotoFinder(this._images, this._rules);

  final ImageSource _images;
  final DecisionRules _rules;

  /// The most photos to open for one answer.
  static const int most = 12;

  /// How long photos are opened. After that, one that was opened is chosen, and
  /// its words are read. That took up to 0.8 s on a slow emulator.
  static const Duration openFor = Duration(milliseconds: 900);

  /// As many as Android opens at the same time.
  static const int _lanes = 2;

  /// Nobody waits for the answer any more.
  bool _isOver = false;

  void stop() => _isOver = true;

  /// The first of [photos] that shows people, or else the first one that shows
  /// none. Null when each of them is gone, may be a paper, or has no camera's
  /// details.
  Future<MediaItem?> find(List<CameraPhoto> photos) async {
    final withPeople = Completer<MediaItem?>();
    final checks = <Future<MediaItem?>>[];
    final others = <int, ({OpenedImage opened, SafetyFacts safety})>{};
    var next = 0;
    var isOpening = true;

    Future<void> lane() async {
      while (isOpening && !_isOver && next < photos.length) {
        final at = next++;
        final item = photos[at].item;
        final opened = await _images.open(item.id);
        if (opened == null) continue;
        final safety = SafetyFacts.fromPhone(opened.row, keptByPerson: false);
        if (!_isFromCamera(item, opened, safety)) continue;
        if (!safety.hasPeople) {
          others[at] = (opened: opened, safety: safety);
          continue;
        }
        final check = _isNoPaper(item, opened, safety);
        // `ignore` stays silent about an error here, and `await` still sees it.
        checks.add(check.then((isNone) => isNone ? item : null)..ignore());
        if (await check) {
          isOpening = false;
          if (!withPeople.isCompleted) withPeople.complete(item);
        }
      }
    }

    final lanes = Future.wait(<Future<void>>[
      for (var i = 0; i < _lanes; i++) lane(),
    ]);
    // One with people is the answer at once. Otherwise all are opened first.
    final found = await Future.any(<Future<MediaItem?>>[
      withPeople.future,
      lanes.then((_) => null),
    ]).timeout(openFor, onTimeout: () => null);
    isOpening = false;
    if (found != null) return found;
    // The time was up while the words on one with people were being read.
    for (final check in List.of(checks)) {
      if (await check case final item?) return item;
    }

    // A copy, because an image that is still open can come in late.
    final rest = Map.of(others);
    for (final at in rest.keys.toList()..sort()) {
      if (_isOver) return null;
      final (:opened, :safety) = rest[at]!;
      final item = photos[at].item;
      if (await _isNoPaper(item, opened, safety)) return item;
    }
    return null;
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
    final text = opened.text ?? await _images.words(item.id);
    // It could not be read, so nobody knows.
    return text != null && _rules.saysNoPaper(item, text);
  }
}
