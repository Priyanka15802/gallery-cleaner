import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'src/app.dart';
import 'src/pretend_gallery.dart';
import 'src/state/phone_language.dart';
import 'src/state/phone_notes.dart';
import 'src/store/phone_store.dart';
import 'src/store/pro_counter.dart';

/// `real` looks at the phone's own photos, `fake` is the pretend gallery. What
/// people install is always a release build, so it is real unless a build asks
/// for the pretend one.
const String _engine = String.fromEnvironment(
  'ENGINE',
  defaultValue: kReleaseMode ? 'real' : 'fake',
);

/// Follows the engine, so a build with real photos never has pretend payments.
const String _store = String.fromEnvironment('STORE', defaultValue: _engine);

void main() {
  if (_engine != 'fake' && _engine != 'real') {
    throw UnsupportedError('ENGINE=$_engine does not exist. Use fake or real.');
  }
  if (_store != 'fake' && _store != 'real') {
    throw UnsupportedError('STORE=$_store does not exist. Use fake or real.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  addKitLicences();
  var moves = 0;
  GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
    if (event is PointerDownEvent) moves = 0;
    if (event is PointerMoveEvent) moves++;
    if (event is PointerDownEvent ||
        event is PointerUpEvent ||
        event is PointerCancelEvent) {
      debugPrint(
        'B71 ${DateTime.now()} ${event.runtimeType} ${event.position} after $moves',
      );
    }
  });
  const isReal = _engine == 'real';
  runApp(
    GalleryApp(
      engine: isReal ? RealEngine() : PretendGallery(),
      store: _store == 'real'
          ? PhoneStore(ProCounter.ofThisPhone())
          : FakeStore(),
      notes: SavedNotes(),
      phoneLanguage: const PhoneLanguage(),
      reminders: isReal ? RealReminders() : FakeReminders(),
    ),
  );
}
