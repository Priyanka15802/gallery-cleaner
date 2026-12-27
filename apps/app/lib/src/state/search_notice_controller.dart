import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/app_text.dart';
import 'scan_controller.dart';

/// "Tell me when it's done": whether the phone will show one notice when the
/// search has finished without the app. For everyone, not only with Pro.
class SearchNoticeController extends ChangeNotifier {
  SearchNoticeController(ReminderApi? phone, this._scan)
    : _phone = phone is SearchNoticeApi ? phone! as SearchNoticeApi : null {
    if (!exist) return;
    // Notices can be allowed or blocked in the phone's settings.
    _lifecycle = AppLifecycleListener(onResume: refresh);
    _wasRunning = _scan.isRunning;
    _scan.addListener(_onScan);
    refresh();
  }

  final SearchNoticeApi? _phone;
  final ScanController _scan;
  AppLifecycleListener? _lifecycle;
  bool _wasRunning = false;
  bool _gone = false;

  /// Calls wait for each other, because the phone's own question sends the app
  /// to the back and brings it to the front again.
  Future<void> _last = Future<void>.value();

  AppText? _text;
  String? _spoken;

  /// False when this build cannot show the notice. Then nothing offers it.
  bool get exist => _phone != null;

  ReminderStatus _state = ReminderStatus.off;
  ReminderStatus get state => _state;

  bool _busy = false;
  bool get busy => _busy;

  /// A notice belongs to one search, so another one may begin without it.
  void _onScan() {
    if (_scan.isRunning == _wasRunning) return;
    _wasRunning = _scan.isRunning;
    refresh();
  }

  void refresh() => unawaited(
    _inTurn(() async {
      _set(await _phone!.searchNotice());
      await _agree();
    }),
  );

  /// The phone shows the notice while the app is not open, so it has to know the
  /// words beforehand.
  void speak(AppText text) {
    _text = text;
    if (exist) unawaited(_inTurn(_agree));
  }

  /// The person tapped the button. False when it did not work.
  Future<bool> choose({required bool on}) async {
    _busy = true;
    notifyListeners();
    final worked = await _inTurn(on ? _tell : _dontTell);
    _busy = false;
    if (!_gone) notifyListeners();
    return worked;
  }

  /// For erasing the app's data. Throws when it did not work.
  Future<void> forget() async {
    if (!exist) return;
    if (!await _inTurn(_dontTell)) throw Exception('A notice still waits.');
  }

  Future<void> _tell() async {
    final text = _text!;
    _set(
      await _phone!.tellWhenDone(
        channelName: text.noticeChannel,
        title: text.noticeTitle,
        body: text.noticeBody('{count}'),
        bodyWithNone: text.noticeBodyNone,
      ),
    );
    _spoken = text.localeName;
  }

  Future<void> _dontTell() async {
    await _phone!.dontTell();
    _set(ReminderStatus.off);
  }

  /// Hands over the words again after another language was chosen. Only when
  /// notices are allowed, so that the phone never asks without a tap.
  Future<void> _agree() async {
    if (_state == ReminderStatus.on &&
        _text != null &&
        _spoken != _text!.localeName) {
      await _tell();
    }
  }

  void _set(ReminderStatus value) {
    if (_gone || value == _state) return;
    _state = value;
    notifyListeners();
  }

  Future<bool> _inTurn(Future<void> Function() step) {
    final done = _last.then((_) async {
      if (_gone) return false;
      try {
        await step();
        return true;
      } on Exception {
        // What was true before still holds.
        return false;
      }
    });
    _last = done;
    return done;
  }

  @override
  void dispose() {
    _gone = true;
    _scan.removeListener(_onScan);
    _lifecycle?.dispose();
    super.dispose();
  }
}
