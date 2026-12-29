import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Whether the phone's battery is low or the phone is warm, so that the
/// moments that only decorate stand still (C42, `KitStill`).
///
/// Asks the phone when the app comes to the front and then once a minute
/// while it stays there. Until the phone answers, and when it cannot, it says
/// yes: what only decorates is not worth a doubt. So on a computer, in tests,
/// the moments stand still unless a test answers for the phone.
class PhoneTired extends ChangeNotifier {
  PhoneTired({this.every = const Duration(minutes: 1)});

  /// `MainActivity.kt` and `AppDelegate.swift` answer it.
  static const MethodChannel phone = MethodChannel('app/tired');

  final Duration every;
  AppLifecycleListener? _lifecycle;
  Timer? _timer;
  bool _tired = true;

  bool get tired => _tired;

  void start() {
    _lifecycle = AppLifecycleListener(
      onShow: () => _follow(inFront: true),
      onHide: () => _follow(inFront: false),
    );
    _follow(inFront: true);
  }

  void _follow({required bool inFront}) {
    _timer?.cancel();
    _timer = null;
    if (!inFront) return;
    unawaited(read());
    _timer = Timer.periodic(every, (_) => unawaited(read()));
  }

  Future<void> read() async {
    bool tired;
    try {
      tired = await phone.invokeMethod<bool>('read') ?? false;
    } on MissingPluginException {
      tired = true;
    } on PlatformException {
      tired = true;
    }
    if (tired == _tired) return;
    _tired = tired;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }
}
