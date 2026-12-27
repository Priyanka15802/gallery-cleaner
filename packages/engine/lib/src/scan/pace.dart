import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';

import 'condition_messages.g.dart';

/// How hard a search may work the phone.
enum Pace {
  full,

  /// One image at a time, and a break after each as long as the image took,
  /// because the phone is getting warm.
  gentle,

  /// Nothing until the phone has cooled down.
  tooHot,

  /// Nothing until the phone charges.
  batteryLow;

  /// For the app. Null while images are read.
  ScanRest? get rest => switch (this) {
    full || gentle => null,
    tooHot => ScanRest.phoneIsHot,
    batteryLow => ScanRest.batteryIsLow,
  };

  bool get isRest => rest != null;

  /// How many of [most] images may be open at the same time.
  int lanes(int most) => switch (this) {
    full => most,
    gentle => 1,
    tooHot || batteryLow => 0,
  };
}

/// Below this a search rests, unless the phone is plugged in.
const int lowBatteryPercent = 15;

Pace paceFor(ConditionFacts facts, {required bool isIphone}) {
  // Android: 1 light, 2 moderate, 3 severe. From severe on it slows everything
  // down. iPhone: 1 fair, 2 serious, where Apple asks apps to do less.
  final hot = isIphone ? 2 : 3;
  if (facts.heat >= hot) return Pace.tooHot;
  final battery = facts.batteryPercent;
  if (battery != null && battery < lowBatteryPercent && !facts.isPluggedIn) {
    return Pace.batteryLow;
  }
  return facts.heat > 0 ? Pace.gentle : Pace.full;
}

/// Asks the phone from time to time how hard a search may work.
final class PaceKeeper {
  PaceKeeper(
    this._phone, {
    required this.isIphone,
    this.every = const Duration(seconds: 3),
  });

  final ConditionApi _phone;
  final bool isIphone;

  /// The phone is not asked more often than this.
  final Duration every;

  Pace _pace = Pace.full;
  Stopwatch? _sinceAsked;
  final Completer<void> _stopped = Completer<void>();

  /// As the phone was when last asked.
  Pace get latest => _pace;

  /// Completes with [stop].
  Future<void> get stopped => _stopped.future;

  /// Ends a [pause] at once.
  void stop() {
    if (!_stopped.isCompleted) _stopped.complete();
  }

  Future<Pace> now() async {
    final since = _sinceAsked;
    if (since != null && since.elapsed < every) return _pace;
    _sinceAsked = Stopwatch()..start();
    try {
      _pace = paceFor(await _phone.condition(), isIphone: isIphone);
    } on PlatformException {
      // A phone that cannot say how it is must not end the search.
      _pace = Pace.full;
    }
    return _pace;
  }

  /// Lasts until it is time to ask the phone again, or for [time].
  Future<void> pause([Duration? time]) async {
    final over = Completer<void>();
    final timer = Timer(time ?? every, over.complete);
    await Future.any(<Future<void>>[over.future, _stopped.future]);
    timer.cancel();
  }
}
