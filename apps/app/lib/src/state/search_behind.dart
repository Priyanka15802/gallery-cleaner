import 'package:contracts/contracts.dart';

import '../../l10n/app_text.dart';

/// Whether a search goes on while the person uses other apps, and the words of
/// the notification that the phone may show meanwhile.
class SearchBehind {
  SearchBehind(EngineApi engine)
    : _phone = engine is BehindApi ? engine as BehindApi : null;

  final BehindApi? _phone;
  AppText? _text;
  String? _named;

  bool _isPossible = false;

  /// False until the phone has said yes. Only then may a text say so.
  bool get isPossible => _isPossible;

  Future<void> ask() async {
    try {
      _isPossible = await _phone?.goesOnBehind() ?? false;
    } on Exception {
      _isPossible = false;
    }
  }

  /// The words in the language of the app. After another language was chosen,
  /// the phone learns the new ones at once.
  Future<void> speak(AppText text) async {
    _text = text;
    if (_named != null && _named != text.localeName) await _name();
  }

  /// To be called right before each search, because without words nothing goes
  /// on behind other apps. The words are handed over at once.
  Future<void> prepare() async {
    final named = _name();
    await ask();
    await named;
  }

  Future<void> _name() async {
    final text = _text;
    if (text == null) return;
    try {
      await _phone?.nameSearchBehind(
        channelName: text.behindChannel,
        title: text.scanLooking,
        stop: text.scanStop,
      );
      _named = text.localeName;
    } on Exception {
      // The search itself does not need them.
    }
  }
}
