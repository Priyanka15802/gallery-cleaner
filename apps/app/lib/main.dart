import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'src/app.dart';
import 'src/pretend_gallery.dart';
import 'src/state/phone_notes.dart';
import 'src/state/phone_reminders.dart';
import 'src/store/phone_store.dart';
import 'src/store/pro_counter.dart';

/// `fake` is the pretend gallery. The real engine joins in task B8.
const String _engine = String.fromEnvironment('ENGINE', defaultValue: 'fake');

/// Follows the engine, so a build with real photos never has pretend payments.
const String _store = String.fromEnvironment('STORE', defaultValue: _engine);

void main() {
  if (_engine != 'fake') {
    throw UnsupportedError('ENGINE=$_engine does not exist yet. Use fake.');
  }
  if (_store != 'fake' && _store != 'real') {
    throw UnsupportedError('STORE=$_store does not exist. Use fake or real.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  addKitLicences();
  final store = _store == 'real'
      ? PhoneStore(ProCounter.ofThisPhone())
      : FakeStore();
  final notes = SavedNotes();
  runApp(
    GalleryApp(
      engine: PretendGallery(),
      store: store,
      notes: notes,
      // The real ones join with the real engine in task B8.
      reminders: PretendReminders(notes),
    ),
  );
}
