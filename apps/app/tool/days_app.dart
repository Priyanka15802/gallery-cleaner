import 'package:app/src/app.dart';
import 'package:app/src/state/phone_language.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// The app as in `lib/main.dart` on the real engine, for `days_on_emulator.py`, but with a
/// pretend store: an emulator has no shop, and Pro has to last from start to start. Nobody
/// ever gets this build.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      phoneLanguage: const PhoneLanguage(),
      reminders: RealReminders(),
    ),
  );
}
