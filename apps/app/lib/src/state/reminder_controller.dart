import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/app_text.dart';
import 'scan_controller.dart';
import 'search_notice_controller.dart';

/// Keeps festival reminders in step with what the person chose, the language,
/// Pro, and the phone's own settings.
class ReminderController extends ChangeNotifier {
  ReminderController(this._phone, StoreApi store) {
    if (_phone == null) return;
    _watching = store.status().listen((pro) {
      _pro = pro;
      notifyListeners();
      unawaited(_inTurn(_agree));
    });
    // Notices can be allowed or blocked in the phone's settings.
    _lifecycle = AppLifecycleListener(onResume: refresh);
    refresh();
  }

  final ReminderApi? _phone;
  StreamSubscription<ProStatus>? _watching;
  AppLifecycleListener? _lifecycle;
  bool _gone = false;

  /// Calls wait for each other, because the phone's own question sends the app
  /// to the back and brings it to the front again.
  Future<void> _last = Future<void>.value();

  AppText? _text;
  String? _spoken;
  ProStatus _pro = ProStatus.unknown;

  /// False when this build has no reminders. Then nothing offers them.
  bool get exist => _phone != null;

  bool get hasPro => _pro == ProStatus.pro;

  ReminderStatus _state = ReminderStatus.off;
  ReminderStatus get state => _state;

  bool _busy = false;
  bool get busy => _busy;

  void refresh() => unawaited(
    _inTurn(() async {
      _set(await _phone!.status());
      await _agree();
    }),
  );

  /// The phone shows the notice while the app is closed, so it has to know the
  /// words beforehand.
  void speak(AppText text) {
    _text = text;
    if (exist) unawaited(_inTurn(_agree));
  }

  /// False when it did not work.
  Future<bool> choose({required bool on}) async {
    _busy = true;
    notifyListeners();
    final worked = await _inTurn(on ? _turnOn : _turnOff);
    _busy = false;
    if (!_gone) notifyListeners();
    return worked;
  }

  /// For erasing the app's data. Throws when it did not work.
  Future<void> forget() async {
    if (!exist) return;
    if (!await _inTurn(_turnOff)) throw Exception('Reminders are still on.');
  }

  Future<void> _turnOn() async {
    final text = _text!;
    _set(
      await _phone!.turnOn(
        channelName: text.remindersTitle,
        title: text.reminderNoticeTitle,
        body: text.reminderNotice('{count}'),
        bodyWithoutCount: text.reminderNoticePlain,
      ),
    );
    _spoken = text.localeName;
  }

  Future<void> _turnOff() async {
    await _phone!.turnOff();
    _set(ReminderStatus.off);
  }

  Future<void> _agree() async {
    if (_state == ReminderStatus.off) return;
    if (_pro == ProStatus.free) {
      // The payment was given back. "Unknown" is not a reason.
      await _turnOff();
    } else if (_state == ReminderStatus.on &&
        _text != null &&
        _spoken != _text!.localeName) {
      await _turnOn();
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
    unawaited(_watching?.cancel());
    _lifecycle?.dispose();
    super.dispose();
  }
}

/// Tells the reminders and the notice after a search which language the app speaks now.
class ReminderWords extends StatefulWidget {
  const ReminderWords({
    required this.reminders,
    required this.notice,
    required this.scan,
    required this.child,
    super.key,
  });

  final ReminderController reminders;
  final SearchNoticeController notice;
  final ScanController scan;
  final Widget child;

  @override
  State<ReminderWords> createState() => _ReminderWordsState();
}

class _ReminderWordsState extends State<ReminderWords> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final text = AppText.of(context);
    widget.reminders.speak(text);
    widget.notice.speak(text);
    widget.scan.speak(text);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
