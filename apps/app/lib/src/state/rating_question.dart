import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'phone_notes.dart';

/// When the app may ask for a rating: after the third clean, and once more
/// half a year later at the soonest. Never a third time, never again after a
/// tap on "Rate", and never after a clean in which something failed.
class RatingQuestion {
  RatingQuestion(this._notes, this._now);

  static const int firstAfter = 3;
  static const int mostTimes = 2;
  static const Duration pause = Duration(days: 180);

  static const String _cleans = 'cleans';
  static const String _times = 'rating_asked_times';
  static const String _last = 'rating_asked_last';

  final PhoneNotes _notes;
  final DateTime Function() _now;

  /// Counts a clean. True when the question may stand after it.
  Future<bool> cleaned({required bool allWell}) async {
    try {
      final cleans = await _number(_cleans) + 1;
      await _notes.write(_cleans, '$cleans');
      if (!allWell || cleans < firstAfter) return false;
      final times = await _number(_times);
      if (times == 0) return true;
      if (times >= mostTimes) return false;
      final last = DateTime.tryParse(await _notes.read(_last) ?? '');
      return last != null && _now().difference(last) >= pause;
    } on Exception {
      return false;
    }
  }

  /// Written down before the question shows. False: it could not be, and then
  /// nobody is asked, because the app would not know that it did.
  Future<bool> asking() async {
    try {
      await _notes.write(_last, _now().toIso8601String());
      await _notes.write(_times, '${await _number(_times) + 1}');
      return true;
    } on Exception {
      return false;
    }
  }

  /// Went to rate the app, so nobody asks again.
  Future<void> rated() async {
    try {
      await _notes.write(_times, '$mostTimes');
    } on Exception {
      // Then the question may come once more, months later.
    }
  }

  Future<int> _number(String key) async =>
      int.tryParse(await _notes.read(key) ?? '') ?? 0;
}

/// The phone's store. `MainActivity.kt` and `AppDelegate.swift` answer it.
abstract final class PhoneShop {
  static const MethodChannel phone = MethodChannel('app/shop');

  /// Apple allows only its own question for a rating, without any words of ours
  /// (App Review Guidelines, 5.6.1).
  static bool get asksItself => defaultTargetPlatform == TargetPlatform.iOS;

  /// Android: opens the app's page. False when nothing opened.
  static Future<bool> openPage() => _call('page');

  /// iPhone: Apple's own question. Apple decides whether it shows, and does not
  /// tell.
  static Future<void> ask() => _call('ask');

  static Future<bool> _call(String what) async {
    try {
      return await phone.invokeMethod<bool>(what) ?? false;
    } on MissingPluginException {
      // Tests on a computer have no phone.
      return false;
    } on PlatformException {
      return false;
    }
  }
}
