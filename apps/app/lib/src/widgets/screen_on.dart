import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Keeps the phone's screen from going dark while [when] is true and the app
/// is in front. Lets go in every other case, also when it leaves the tree.
///
/// Only one at a time, because the phone has one switch for it.
class ScreenOn extends StatefulWidget {
  const ScreenOn({required this.when, required this.child, super.key});

  final bool when;
  final Widget child;

  /// `MainActivity.kt` and `AppDelegate.swift` answer it.
  static const MethodChannel phone = MethodChannel('app/screen');

  @override
  State<ScreenOn> createState() => _ScreenOnState();
}

class _ScreenOnState extends State<ScreenOn> {
  late final AppLifecycleListener _lifecycle;
  bool _inFront = true;
  bool _on = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => _setInFront(true),
      onHide: () => _setInFront(false),
    );
    _tell(widget.when);
  }

  @override
  void didUpdateWidget(ScreenOn oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tell(widget.when && _inFront);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tell(false);
    super.dispose();
  }

  // One value from the phone, not an option.
  // ignore: avoid_positional_boolean_parameters
  void _setInFront(bool value) {
    _inFront = value;
    _tell(widget.when && _inFront);
  }

  // ignore: avoid_positional_boolean_parameters
  void _tell(bool on) {
    if (on == _on) return;
    _on = on;
    unawaited(_ask(on: on));
  }

  static Future<void> _ask({required bool on}) async {
    try {
      await ScreenOn.phone.invokeMethod<void>('keepOn', on);
    } on MissingPluginException {
      // Tests on a computer have no phone. The search works without this.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
