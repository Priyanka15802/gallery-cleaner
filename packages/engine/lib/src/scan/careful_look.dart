import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;

import '../guards/safety_facts.dart';
import 'pace.dart';
import 'patience.dart';
import 'scan_store.dart';
import 'staged_scan.dart';
import 'without_values.dart';

/// B75: looks for people on the greetings, wishes and sayings of Take a look, as
/// carefully as before a tick in advance, so that the app may offer to tick all
/// of them at once. The search leaves this out, because it never ticks them.
///
/// One image at a time, only while somebody listens, and as gently as a search.
final class CarefulLooker {
  CarefulLooker({
    required this.store,
    required this.images,
    required this.canRead,
    required this.pace,
    required this.patience,
    this.tellEvery = const Duration(seconds: 2),
  });

  final Future<ScanStore> Function() store;
  final ImageSource images;
  final Future<bool> Function() canRead;
  final PaceKeeper pace;
  final Patience patience;
  final Duration tellEvery;

  final Set<StreamController<CarefulLook>> _listeners =
      <StreamController<CarefulLook>>{};
  CarefulLook? _latest;

  /// This one never starts again. The next listener needs a new looker.
  bool get isOver => _isOver;
  bool _isOver = false;

  void stop() {
    _isOver = true;
    pace.stop();
    patience.stop();
    _close();
  }

  Stream<CarefulLook> listen() {
    late final StreamController<CarefulLook> one;
    one = StreamController<CarefulLook>(
      onListen: () {
        if (_isOver) {
          one.close();
          return;
        }
        final isFirst = _listeners.isEmpty;
        _listeners.add(one);
        if (_latest case final latest?) one.add(latest);
        if (isFirst && !_isAtWork) unawaited(_work());
      },
      onCancel: () {
        _listeners.remove(one);
      },
    );
    return one.stream;
  }

  bool _isAtWork = false;
  bool get _isWanted => !_isOver && _listeners.isNotEmpty;

  void _close() {
    for (final one in _listeners.toList()) {
      one.close();
    }
    _listeners.clear();
  }

  Future<void> _work() async {
    _isAtWork = true;
    // Whoever came first may have left while the last image was open. Then the
    // next one finds this still at work.
    try {
      final failed = <String>{};
      while (_isWanted) {
        final now = await (await store()).carefulLook(without: failed);
        final latest = _latest = CarefulLook(
          passed: now.passed,
          waiting: now.waiting,
        );
        for (final one in _listeners.toList()) {
          one.add(latest);
        }
        if (now.toLook.isEmpty) break;
        final since = Stopwatch()..start();
        for (final id in <String>[...now.toLook.sure, ...now.toLook.doubtful]) {
          await _rest();
          if (!_isWanted) return;
          if (!await _look(id)) failed.add(id);
          if (since.elapsed >= tellEvery) break;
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
            context: ErrorDescription('while looking for people'),
          ),
        );
        await _giveBackTries(error);
      }
    } finally {
      _isAtWork = false;
      _isOver = true;
      _close();
    }
  }

  Future<void> _rest() async {
    while (_isWanted && (await pace.now()).isRest) {
      await pace.pause();
    }
  }

  /// Whether it worked, also when it found somebody.
  Future<bool> _look(String id) async {
    final notes = await store();
    // If this image brings the app down, others go first the next time.
    await notes.startReading(<String>[id]);
    final work = Stopwatch()..start();
    CloserLook? look;
    var isStopped = false;
    try {
      look = await patience.wait(images.lookCloser(id), Patience.toLookCloser);
    } on NoAnswer {
      isStopped = _isOver;
    } on PlatformException catch (error) {
      if (error.code == 'channel-error' || !await canRead()) rethrow;
    }
    await notes.saveLooks(
      <String, CloserLook>{id: ?look},
      notTried: isStopped ? <String>[id] : const <String>[],
      alsoUnasked: true,
    );
    if (pace.latest == Pace.gentle) await pace.pause(work.elapsed);
    return look != null;
  }

  /// A full phone or a lost permission says nothing about the image.
  Future<void> _giveBackTries(Object error) async {
    try {
      if (error is DatabaseException || !await canRead()) {
        await (await store()).giveBackTries();
      }
    } catch (_) {
      // Still no room. The store does it before the next search.
    }
  }
}
