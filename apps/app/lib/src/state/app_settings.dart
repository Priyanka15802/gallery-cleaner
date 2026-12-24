import 'package:flutter/widgets.dart';

/// What the person chose for this app. Kept in memory until task B7.
class AppSettings extends ChangeNotifier {
  Locale? _locale;

  /// Null means: the same language as the phone.
  Locale? get locale => _locale;

  set locale(Locale? value) {
    if (value == _locale) return;
    _locale = value;
    notifyListeners();
  }
}
