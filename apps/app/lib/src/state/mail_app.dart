import 'package:flutter/services.dart';

import '../brand.g.dart';

/// The person's own mail app, for writing to us. This app sends nothing: the
/// person reads the mail, changes it and sends it, or does not.
abstract final class MailApp {
  /// `MainActivity.kt` and `AppDelegate.swift` answer it.
  static const MethodChannel phone = MethodChannel('app/mail');

  /// Opens a new mail to us. False when no mail app opened.
  static Future<bool> write() async {
    try {
      final model = await phone.invokeMethod<String>('model');
      return await phone.invokeMethod<bool>('open', link(model)) ?? false;
    } on MissingPluginException {
      // Tests on a computer have no phone.
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// The app's version and the phone's model stand below an empty space for
  /// the person's own words.
  static String link(String? model) {
    final text = <String>[
      '',
      '',
      '',
      '${Brand.name} ${Brand.version}',
      if (model != null && model.isNotEmpty) model,
    ].join('\r\n');
    // Not `queryParameters`, which writes a space as "+", and mail apps show it.
    return 'mailto:${Brand.supportEmail}'
        '?subject=${Uri.encodeComponent(Brand.name)}'
        '&body=${Uri.encodeComponent(text)}';
  }
}
