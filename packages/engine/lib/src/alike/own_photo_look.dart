import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;

import '../guards/image_look.dart';
import '../rules/decision_rules.dart';
import '../scan/pace.dart';
import '../scan/patience.dart';
import '../scan/without_values.dart';
import 'moment_print.dart';
import 'moment_taken.dart';
import 'own_photo_source.dart';
import 'own_photo_store.dart';
import 'photo_quality.dart';

/// B78: looks at the person's own photos for several shots of one moment, and
/// for blurred and dark ones. The search for forwards never opens these.
///
/// One photo at a time, only while somebody listens and no search is at work,
/// and as gently as a search.
final class OwnPhotoLooker {
  OwnPhotoLooker({
    required this.store,
    required this.photos,
    required this.rules,
    required this.isIphone,
    required this.canRead,
    required this.seesEverything,
    required this.mustWait,
    required this.pace,
    required this.patience,
    this.tellEvery = const Duration(seconds: 1),
    this.wait = const Duration(seconds: 2),
  });

  final Future<OwnPhotoStore> Function() store;
  final OwnPhotoSource photos;
  final Future<DecisionRules> Function() rules;
  final bool isIphone;
  final Future<bool> Function() canRead;

  /// Whether the phone shows us every photo. If not, one that is not listed has
  /// not left the gallery.
  final Future<bool> Function() seesEverything;

  /// While this is true no photo is opened.
  final bool Function() mustWait;

  /// How often [mustWait] is asked.
  final Duration wait;
  final PaceKeeper pace;
  final Patience patience;
  final Duration tellEvery;

  late final StreamController<OwnPhotosLook> _out =
      StreamController<OwnPhotosLook>.broadcast(
        onListen: () {
          if (!_isAtWork && !_isOver) unawaited(_work());
        },
      );
  OwnPhotosLook? _latest;

  /// This one never starts again. The next listener needs a new looker.
  bool get isOver => _isOver;
  bool _isOver = false;
  bool _isAtWork = false;

  bool get _isWanted => !_isOver && _out.hasListener;

  void stop() {
    _isOver = true;
    pace.stop();
    patience.stop();
    unawaited(_out.close());
  }

  Stream<OwnPhotosLook> listen() async* {
    if (_isOver) return;
    if (_latest case final latest?) yield latest;
    yield* _out.stream;
  }

  Stopwatch? _sinceTold;

  void _tell(int done, int total, {bool atOnce = false}) {
    final since = _sinceTold;
    if (!atOnce && since != null && since.elapsed < tellEvery) return;
    _sinceTold = Stopwatch()..start();
    final now = _latest = OwnPhotosLook(done: min(done, total), total: total);
    if (!_out.isClosed) _out.add(now);
  }

  Future<void> _work() async {
    _isAtWork = true;
    try {
      // Whoever came first may have left. Then the next one finds this at work.
      while (_isWanted) {
        await _waitForSearch();
        if (!_isWanted) break;
        final notes = await store();
        if (await seesEverything()) await notes.tidy();
        final all = await notes.all(isIphone: isIphone);
        var done = all.where((p) => p.isDone || p.isGivenUp).length;
        _tell(done, all.length, atOnce: true);
        final runs = runsToOpen(all);
        // Photos that came or changed meanwhile are for the next listener.
        if (runs.isEmpty) break;
        var isWhole = true;
        for (final run in runs) {
          final fresh = run.where((p) => !p.isDone).length;
          final wasSeen = await _lookAt(run, (part) {
            _tell(done + min(part, fresh), all.length);
          });
          if (!wasSeen) {
            isWhole = false;
            break;
          }
          done += fresh;
        }
        if (isWhole) {
          _tell(all.length, all.length, atOnce: true);
          break;
        }
      }
    } catch (error, stack) {
      // Erasing the app's data closes the store under it.
      if (!_isOver) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: withoutValues(error),
            stack: stack,
            library: 'engine',
            context: ErrorDescription("while looking at the person's photos"),
          ),
        );
      }
    } finally {
      _isAtWork = false;
      _isOver = true;
      if (!_out.isClosed) unawaited(_out.close());
    }
  }

  Future<void> _waitForSearch() async {
    while (_isWanted) {
      if (mustWait()) {
        await Future<void>.delayed(wait);
      } else if ((await pace.now()).isRest) {
        await pace.pause();
      } else {
        return;
      }
    }
  }

  /// Photos that were taken one after the other. False when nobody listens any
  /// more. Nothing of it is then saved.
  Future<bool> _lookAt(
    List<OwnPhotoFacts> run,
    void Function(int done) tell,
  ) async {
    final notes = await store();
    final moments = _Moments();
    final seen = <String, _Seen>{};
    for (final (at, photo) in run.indexed) {
      await _waitForSearch();
      if (!_isWanted) return false;
      final id = photo.item.id;
      await notes.start(id);
      final work = Stopwatch()..start();
      final one = await _ask(
        id,
        () => _measured(id, withPrint: run.length > 1),
      );
      if (one != null) {
        final print = one.print;
        // A print is large, and a wedding has hundreds of photos.
        seen[id] = _withoutPrint(one);
        // A paper is no moment.
        if (print != null && !one.mayMatter) {
          await moments.add(id, photo.taken!.at, print);
        }
      } else if (_isOver) {
        await notes.giveBack(id);
        return false;
      }
      tell(at + 1);
      if (pace.latest == Pace.gentle) await pace.pause(work.elapsed);
    }
    final groups = moments.groups;
    final frames = <String, Frame>{for (final group in groups) ...group};
    final alone = seen.keys.toSet().difference(<String>{
      for (final group in groups) ...group.keys,
    });
    final checked = <String, SeenPhoto>{};
    final papers = <String>{};
    for (final group in groups) {
      if (!_isWanted) return false;
      final best = group.keys.reduce(
        (a, b) => seen[b]!.sharpness > seen[a]!.sharpness ? b : a,
      );
      // A paper that was photographed twice. The other shots show the same.
      if (await _mayMatter(best)) papers.addAll(group.keys);
    }
    for (final MapEntry(key: id, value: one) in seen.entries) {
      if (!_isWanted) return false;
      checked[id] = alone.contains(id) && one.poor != PoorPhoto.no
          ? await _checked(id, one)
          : (
              id: id,
              sharpness: one.sharpness,
              poor: one.poor,
              hasPerson: null,
              mayMatter: one.mayMatter || papers.contains(id),
            );
    }
    if (_isOver) return false;
    await notes.save(checked.values.toList(), <String, String>{
      for (final group in groups)
        for (final id in group.keys) id: group.keys.first,
    }, frames);
    return true;
  }

  /// The small copy that the phone keeps may be softer than the photo itself, so
  /// before anybody is told that a photo is blurred, the photo itself is opened.
  Future<SeenPhoto> _checked(String id, _Seen one) async {
    await _waitForSearch();
    final pixels = await _ask(id, () => photos.fresh(id));
    final own = pixels == null
        ? null
        : await _measureInBackground(pixels, withPrint: false);
    final poor = own?.poor ?? PoorPhoto.no;
    var mayMatter = one.mayMatter || (own?.mayMatter ?? true);
    bool? hasPerson;
    if (poor != PoorPhoto.no && !mayMatter) {
      mayMatter = await _mayMatter(id);
      if (!mayMatter) {
        final look = await _ask(
          id,
          () => photos.lookCloser(id),
          Patience.toLookCloser,
        );
        hasPerson = look == null
            ? null
            : look.faces.isNotEmpty || look.showsPerson;
      }
    }
    return (
      id: id,
      sharpness: own?.sharpness ?? one.sharpness,
      poor: poor,
      hasPerson: hasPerson,
      mayMatter: mayMatter,
    );
  }

  /// Something that can be read is of use, also on a blurred photo. True as well
  /// when it is not known.
  Future<bool> _mayMatter(String id) async {
    await _waitForSearch();
    final words = await _ask(id, () => photos.words(id));
    if (words == null) return true;
    final item = MediaItem(
      id: id,
      source: MediaSource.camera,
      bytes: 0,
      width: 0,
      height: 0,
      addedAt: DateTime.now(),
    );
    return words.seesUnread || !(await rules()).saysNoPaper(item, words.text);
  }

  Future<_Seen?> _measured(String id, {required bool withPrint}) async {
    final pixels = await photos.kept(id);
    return pixels == null
        ? null
        : _measureInBackground(pixels, withPrint: withPrint);
  }

  /// Null when the photo does not open. The others go on without it.
  Future<T?> _ask<T>(
    String id,
    Future<T?> Function() question, [
    int steps = Patience.toOpen,
  ]) async {
    try {
      return await patience.wait(question(), steps);
    } on NoAnswer {
      return null;
    } on PlatformException catch (error) {
      if (error.code == 'channel-error' || !await canRead()) {
        try {
          await (await store()).giveBack(id);
        } on DatabaseException {
          // No room. It counts as a try, and two more are left.
        }
        rethrow;
      }
      return null;
    }
  }
}

/// A longer one is cut, because nothing of it is saved before its end.
const int _longestRun = 100;

/// Photos that have to be opened, those that were taken one after the other
/// together, the newest first. Where only one of them is new, the others are
/// opened again, because nobody has kept what they look like.
@visibleForTesting
List<List<OwnPhotoFacts>> runsToOpen(List<OwnPhotoFacts> photos) {
  final runs = <List<OwnPhotoFacts>>[
    for (final photo in photos)
      if (photo.taken == null) <OwnPhotoFacts>[photo],
  ];
  final byClock = <String, List<OwnPhotoFacts>>{};
  for (final photo in photos) {
    if (photo.taken case final taken?) {
      (byClock[taken.clock] ??= <OwnPhotoFacts>[]).add(photo);
    }
  }
  for (final sameClock in byClock.values) {
    sameClock.sort((a, b) {
      final byTime = a.taken!.at.compareTo(b.taken!.at);
      return byTime != 0 ? byTime : a.item.id.compareTo(b.item.id);
    });
    OwnPhotoFacts? before;
    for (final photo in sameClock) {
      if (before != null &&
          runs.last.length < _longestRun &&
          photo.taken!.at.difference(before.taken!.at) <= oneMoment) {
        runs.last.add(photo);
      } else {
        runs.add(<OwnPhotoFacts>[photo]);
      }
      before = photo;
    }
  }
  return runs
      .map((run) => run.where((p) => !p.isGivenUp).toList())
      .where((run) => run.any((p) => !p.isDone))
      .toList()
    ..sort((a, b) => b.last.item.addedAt.compareTo(a.last.item.addedAt));
}

/// Puts shots together while they come, in the order in which they were taken.
final class _Moments {
  final List<_Moment> _open = <_Moment>[];
  final List<Map<String, Frame>> _closed = <Map<String, Frame>>[];

  /// The shots of each moment, and what part of it each of them shows.
  Iterable<Map<String, Frame>> get groups => <Map<String, Frame>>[
    ..._closed,
    for (final moment in _open) moment.shots,
  ].where((shots) => shots.length > 1);

  Future<void> add(String id, DateTime at, MomentPrint print) async {
    _open.removeWhere((moment) {
      if (at.difference(moment.began) <= oneMoment) return false;
      _closed.add(moment.shots);
      return true;
    });
    // The first shot as well as the latest: a chain of small changes could join
    // two that look different.
    final others = <(MomentPrint, MomentPrint)>[
      for (final moment in _open.reversed) (moment.first, moment.latest),
    ];
    final found = others.isEmpty ? null : await _findIn(others, print);
    if (found == null) {
      _open.add(_Moment(id, at, print));
    } else {
      final (:place, :frame) = found;
      _open.reversed.elementAt(place)
        ..shots[id] = frame
        ..latest = print;
    }
  }

  static Future<({int place, Frame frame})?> _findIn(
    List<(MomentPrint, MomentPrint)> others,
    MomentPrint print,
  ) => Isolate.run(() {
    for (final (place, (first, latest)) in others.indexed) {
      final frame = first.frameOf(print);
      if (frame != null &&
          (identical(first, latest) || latest.looksLike(print))) {
        return (place: place, frame: frame);
      }
    }
    return null;
  });
}

final class _Moment {
  _Moment(String id, this.began, this.first)
    : shots = <String, Frame>{id: first.frame},
      latest = first;

  /// In the order in which they were taken.
  final Map<String, Frame> shots;
  final DateTime began;
  final MomentPrint first;
  MomentPrint latest;
}

_Seen _withoutPrint(_Seen one) => (
  sharpness: one.sharpness,
  poor: one.poor,
  mayMatter: one.mayMatter,
  print: null,
);

typedef _Seen = ({
  double sharpness,
  PoorPhoto poor,
  bool mayMatter,
  MomentPrint? print,
});

// Away from the screen's own thread. These stand outside the class, so that
// nothing else is sent along.

Future<_Seen> _measureInBackground(
  PhotoPixels pixels, {
  required bool withPrint,
}) => Isolate.run(() => _measure(pixels, withPrint: withPrint));

_Seen _measure(PhotoPixels pixels, {required bool withPrint}) {
  final (:rgba, :width, :height) = pixels;
  final quality = PhotoQuality.fromRgba(rgba, width: width, height: height);
  final small = shrink(pixels, MomentPrint.previewSide);
  final look = ImageLook.fromRgba(
    small.rgba,
    width: small.width,
    height: small.height,
  );
  return (
    sharpness: quality?.sharpness ?? 0,
    poor: switch (quality) {
      PhotoQuality(isDark: true) => PoorPhoto.dark,
      PhotoQuality(isBlurred: true) => PoorPhoto.blurred,
      _ => PoorPhoto.no,
    },
    mayMatter: look.isPage || look.isPlainAndLight,
    print: withPrint
        ? MomentPrint.fromRgba(
            small.rgba,
            width: small.width,
            height: small.height,
          )
        : null,
  );
}

/// The same picture with a longer side of [side], each pixel the average of
/// those it stands for. A smaller one stays as it is.
@visibleForTesting
PhotoPixels shrink(PhotoPixels from, int side) {
  final scale = side / max(from.width, from.height);
  if (scale >= 1) return from;
  final width = max(1, (from.width * scale).round());
  final height = max(1, (from.height * scale).round());
  final rgba = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    final top = y * from.height ~/ height;
    final bottom = max(top + 1, (y + 1) * from.height ~/ height);
    for (var x = 0; x < width; x++) {
      final left = x * from.width ~/ width;
      final right = max(left + 1, (x + 1) * from.width ~/ width);
      final n = (bottom - top) * (right - left);
      var r = 0, g = 0, b = 0;
      for (var j = top; j < bottom; j++) {
        var at = (j * from.width + left) * 4;
        for (var i = left; i < right; i++, at += 4) {
          r += from.rgba[at];
          g += from.rgba[at + 1];
          b += from.rgba[at + 2];
        }
      }
      final to = (y * width + x) * 4;
      rgba[to] = r ~/ n;
      rgba[to + 1] = g ~/ n;
      rgba[to + 2] = b ~/ n;
      rgba[to + 3] = 255;
    }
  }
  return (rgba: rgba, width: width, height: height);
}
