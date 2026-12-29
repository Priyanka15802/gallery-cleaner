import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'phone_language.dart';
import 'phone_notes.dart';

/// The languages of the app, each written in its own script, because that is
/// how a person finds their own.
const Map<String, String> languages = <String, String>{
  'en': 'English',
  'hi': 'हिन्दी',
  'mr': 'मराठी',
};

/// Written, but waiting for a native speaker to read them. They are never
/// offered and never chosen for a phone in that language. Move one into
/// [languages] once it has been read.
const Map<String, String> waitingForReader = <String, String>{
  'gu': 'ગુજરાતી',
  'bn': 'বাংলা',
  'ta': 'தமிழ்',
  'te': 'తెలుగు',
};

/// How much larger than the phone's own text this app writes.
enum TextSize {
  phone(1),
  large(1.25),
  largest(1.5);

  const TextSize(this.factor);

  final double factor;
}

/// What the person chose for this app. Remembered after a restart.
class AppSettings extends ChangeNotifier {
  AppSettings(this._notes, {this._locale, this._phone});

  static const String _localeKey = 'settings_language';

  /// Written once the phone knows the choice. Without it, an empty answer from
  /// the phone may only mean that it learnt to keep the choice after an update.
  static const String _sharedKey = 'settings_language_shared';
  static const String _sizeKey = 'settings_text_size';

  final PhoneNotes _notes;

  /// The phone's own setting for this app. Null: only the app knows the choice.
  final PhoneLanguage? _phone;

  Locale? _locale;

  /// Null means: the same language as the phone.
  Locale? get locale => _locale;

  set locale(Locale? value) {
    if (value == _locale) return;
    _locale = value;
    notifyListeners();
    unawaited(_save(_localeKey, value?.languageCode));
    unawaited(_phone?.write(value?.languageCode));
  }

  TextSize _textSize = TextSize.phone;
  TextSize get textSize => _textSize;

  set textSize(TextSize value) {
    if (value == _textSize) return;
    _textSize = value;
    notifyListeners();
    unawaited(_save(_sizeKey, value == TextSize.phone ? null : value.name));
  }

  /// Reads the choices from the last time.
  Future<void> load() async {
    try {
      final language = await _notes.read(_localeKey);
      final size = await _notes.read(_sizeKey);
      if (language != null) _locale = Locale(language);
      _textSize = TextSize.values.asNameMap()[size] ?? TextSize.phone;
      notifyListeners();
    } on Exception {
      // The phone's own language and text size are a safe start.
    }
    await followPhone();
  }

  /// Takes over what the person chose for this app in the phone's settings.
  /// Asked at the start and each time the app comes back to the front.
  Future<void> followPhone() async {
    final phone = _phone;
    if (phone == null) return;
    final before = _locale;
    final chosen = await phone.read();
    // A choice made in the app in the meantime is the newer one.
    if (chosen == null || _locale != before) return;
    try {
      final shared = await _notes.read(_sharedKey) != null;
      if (_locale != before) return;
      if (!shared) await _notes.write(_sharedKey, 'yes');
      if (!shared && chosen.isEmpty && before != null) {
        await phone.write(before.languageCode);
        return;
      }
    } on Exception {
      // Then the phone's answer counts.
    }
    if (_locale != before) return;
    final locale = languages.containsKey(chosen) ? Locale(chosen) : null;
    if (locale == before) return;
    _locale = locale;
    notifyListeners();
    await _save(_localeKey, locale?.languageCode);
  }

  /// Back to the phone's language and text size. The notes themselves are
  /// erased by the caller.
  void reset() {
    _locale = null;
    _textSize = TextSize.phone;
    notifyListeners();
    unawaited(_phone?.write(null));
  }

  Future<void> _save(String key, String? value) async {
    try {
      await _notes.write(key, value);
    } on Exception {
      // The choice still holds until the app closes.
    }
  }
}

/// Makes the phone's text size larger by a factor, up to twice the normal
/// size, which every screen is tested for. Never smaller than the phone's own.
///
/// The phone's own scaler reads the setting anew at every call, so one that is
/// already in use changes when the person changes the setting, and text is
/// drawn at a size it was not measured for. This one notes the phone's sizes
/// when it is made and never changes.
@immutable
class LargerText extends TextScaler {
  LargerText(TextScaler phone, this.factor)
    : _sizes = List<double>.unmodifiable(<double>[
        for (var size = 0; size <= _last; size++) phone.scale(size.toDouble()),
      ]);

  static const double most = 2;

  /// Android enlarges small letters more than large ones, in straight lines
  /// between whole sizes, the last of them 100. Above that it is one factor.
  static const int _last = 100;

  /// The phone's size for each whole size from 0 to [_last].
  final List<double> _sizes;
  final double factor;

  /// The size of running text on an iPhone.
  static const double _text = 17;

  double _phone(double fontSize) {
    final own = _straight(fontSize);
    if (fontSize <= _text) return own;
    // An iPhone goes on to more than three times, but tells only one factor.
    // Its own headings grow less than its text: 28 becomes 58, where 17
    // becomes 53. Double is never taken away.
    return math.min(
      own,
      math.max(fontSize * most, _straight(_text) + (fontSize - _text) / 2),
    );
  }

  double _straight(double fontSize) {
    if (fontSize >= _last) return fontSize * _sizes[_last] / _last;
    final below = fontSize.floor();
    final from = _sizes[below];
    return from + (_sizes[below + 1] - from) * (fontSize - below);
  }

  @override
  double scale(double fontSize) {
    final own = _phone(fontSize);
    return math.max(own, math.min(own * factor, fontSize * most));
  }

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is LargerText &&
      other.factor == factor &&
      listEquals(other._sizes, _sizes);

  @override
  int get hashCode => Object.hash(factor, Object.hashAll(_sizes));
}
