import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/bin_screen.dart';
import 'screens/done_screen.dart';
import 'screens/how_screen.dart';
import 'screens/permission_screen.dart';
import 'screens/privacy_screen.dart';
import 'screens/pro_screen.dart';
import 'screens/review_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/shelves_screen.dart';
import 'screens/source_screen.dart';
import 'screens/welcome_screen.dart';

/// Every screen a person can go to.
///
/// Welcome > Permission > Shelves > Review > Done. Bin, Pro and Settings open
/// on top and go back to where the person was.
abstract final class Routes {
  /// Takes true after the app's data was erased, to say so.
  static const String welcome = '/';
  static const String permission = '/permission';

  /// Scan and reveal: shelves grow here while the scan runs.
  static const String shelves = '/shelves';

  /// Takes a [Shelf].
  static const String review = '/review';

  /// Takes the [BinResult] of the move.
  static const String done = '/done';
  static const String bin = '/bin';
  static const String pro = '/pro';
  static const String settings = '/settings';
  static const String how = '/how';
  static const String privacy = '/privacy';

  /// How to get fewer forwards in the first place.
  static const String source = '/source';

  static Route<void> make(RouteSettings to) => MaterialPageRoute<void>(
    settings: to,
    builder: (_) => switch (to.name) {
      permission => const PermissionScreen(),
      shelves => const ShelvesScreen(),
      review => ReviewScreen(shelf: to.arguments! as Shelf),
      done => DoneScreen(result: to.arguments! as BinResult),
      bin => const BinScreen(),
      pro => const ProScreen(),
      settings => const SettingsScreen(),
      how => const HowScreen(),
      privacy => const PrivacyScreen(),
      source => const SourceScreen(),
      _ => WelcomeScreen(erased: to.arguments == true),
    },
  );
}
