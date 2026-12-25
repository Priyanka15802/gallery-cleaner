import 'package:flutter/services.dart';

/// The language chosen for this app in the phone's own settings, which Android
/// has since version 13 (Settings, Apps, Language).
///
/// The app and the phone share one choice, so that it can be made in either
/// place and both show the same.
class PhoneLanguage {
  const PhoneLanguage();

  /// `MainActivity.kt` answers it.
  static const MethodChannel phone = MethodChannel('app/language');

  /// Empty when none is chosen there, and null when this phone has no such
  /// setting.
  Future<String?> read() async {
    try {
      return await phone.invokeMethod<String>('read');
    } on MissingPluginException {
      // An iPhone, or a test on a computer.
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Null means: the same language as the phone.
  Future<void> write(String? language) async {
    try {
      await phone.invokeMethod<void>('write', language ?? '');
    } on MissingPluginException {
      // The app's own note is enough.
    } on PlatformException {
      // The same.
    }
  }
}
