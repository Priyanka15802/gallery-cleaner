import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'src/app.dart';
import 'src/pretend_gallery.dart';
import 'src/state/phone_notes.dart';

/// `fake` is the pretend gallery. The real engine joins in task B8.
const String _engine = String.fromEnvironment('ENGINE', defaultValue: 'fake');

void main() {
  if (_engine != 'fake') {
    throw UnsupportedError('ENGINE=$_engine does not exist yet. Use fake.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  addKitLicences();
  runApp(
    GalleryApp(
      engine: PretendGallery(),
      store: FakeStore(),
      notes: SavedNotes(),
    ),
  );
}
