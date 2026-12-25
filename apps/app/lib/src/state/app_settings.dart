import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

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
  AppSettings(this._notes, {this._locale});

  static const String _localeKey = 'settings_language';
  static const String _sizeKey = 'settings_text_size';

  final PhoneNotes _notes;

  Locale? _locale;

  /// Null means: the same language as the phone.
  Locale? get locale => _locale;

  set locale(Locale? value) {
    if (value == _locale) return;
    _locale = value;
    notifyListeners();
    unawaited(_save(_localeKey, value?.languageCode));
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
  }

  /// Back to the phone's language and text size. The notes themselves are
  /// erased by the caller.
  void reset() {
    _locale = null;
    _textSize = TextSize.phone;
    notifyListeners();
  }

  Future<void> _save(String key, String? value) async {
    try {
      await _notes.write(key, value);
    } on Exception {
      // The choice still holds until the app closes.
    }
  }
}

/// Makes the phone's text size larger by [factor], up to twice the normal
/// size, which every screen is tested for. Never smaller than the phone's own.
@immutable
class LargerText extends TextScaler {
  const LargerText(this.phone, this.factor);

  static const double most = 2;

  final TextScaler phone;
  final double factor;

  @override
  double scale(double fontSize) {
    final own = phone.scale(fontSize);
    return math.max(own, math.min(own * factor, fontSize * most));
  }

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is LargerText && other.phone == phone && other.factor == factor;

  @override
  int get hashCode => Object.hash(phone, factor);
}
