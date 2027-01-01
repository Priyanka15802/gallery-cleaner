import 'dart:async';

import 'package:app/src/app.dart';
import 'package:app/src/state/phone_language.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:ui_kit/ui_kit.dart';

/// The app as in `lib/main.dart` on the real engine, for `days_on_emulator.py`, but with a
/// pretend store: an emulator has no shop, and Pro has to last from start to start. It
/// notes what a tap leads to and when, for `move_time.py`. Nobody ever gets this build.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('TIMES')) _noteTimes();
  addKitLicences();
  runApp(
    GalleryApp(
      engine: RealEngine(),
      store: FakeStore(
        start: const bool.fromEnvironment('PRO')
            ? ProStatus.pro
            : ProStatus.free,
      ),
      notes: SavedNotes(),
      phoneLanguage: const _ChosenLanguage(),
      reminders: RealReminders(),
    ),
  );
}

/// As if the person had chosen it in the phone's settings, which Android 11 cannot do yet.
class _ChosenLanguage extends PhoneLanguage {
  const _ChosenLanguage();

  @override
  Future<String?> read() async =>
      const String.fromEnvironment('LANGUAGE', defaultValue: 'en');

  @override
  Future<void> write(String? language) async {}
}

/// Writes "TIMES", the milliseconds since the last tap and what happened into the phone's log.
void _noteTimes() {
  final sinceTap = Stopwatch()..start();
  void note(String what) =>
      debugPrint('TIMES ${sinceTap.elapsedMilliseconds} $what');
  GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
    if (event is! PointerUpEvent) return;
    sinceTap.reset();
    note('tap');
  });
  // The phone's own question takes the focus from the app.
  AppLifecycleListener(onStateChange: (state) => note(state.name));
  var before = '';
  Timer.periodic(const Duration(milliseconds: 20), (_) {
    var turning = 0;
    var asked = 0;
    void visit(Element element) {
      if (element.widget is CircularProgressIndicator) turning++;
      if (element.widget is BottomSheet) asked++;
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    final now = 'turning=$turning sheets=$asked';
    if (now != before) note(now);
    before = now;
  });
}
