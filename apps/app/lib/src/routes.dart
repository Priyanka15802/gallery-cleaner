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
import 'screens/space_screen.dart';
import 'screens/videos_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/year_screen.dart';
import 'state/review_controller.dart';
import 'state/year_back.dart';
import 'widgets/lens_flight.dart';

/// Every screen a person can go to.
///
/// Welcome > Permission > Shelves > Review > Done. Bin, Pro and Settings open
/// on top and go back to where the person was. Videos opens from the shelves
/// and asks for its own permission.
abstract final class Routes {
  /// Takes true after the app's data was erased, to say so.
  static const String welcome = '/';
  static const String permission = '/permission';

  /// Scan and reveal: shelves grow here while the scan runs.
  static const String shelves = '/shelves';

  /// Takes a [Shelf], or a [LookGroup] for that one group of Take a look.
  static const String review = '/review';

  /// What is ticked on all shelves together.
  static const String everything = '/everything';

  /// The person's videos.
  static const String videos = '/videos';

  /// The screenshots that are on no shelf.
  static const String screenshots = '/screenshots';

  /// The posters whose day has passed.
  static const String posters = '/posters';

  /// Several shots of one moment, from the person's own camera.
  static const String alike = '/alike';

  /// The person's own photos that are blurred or dark.
  static const String blurred = '/blurred';

  /// News, tips and messages from chats (C51).
  static const String news = '/news';

  /// Takes the [BinResult] of the move, or [Moved].
  static const String done = '/done';
  static const String bin = '/bin';
  static const String pro = '/pro';
  static const String settings = '/settings';
  static const String how = '/how';
  static const String privacy = '/privacy';

  /// How to get fewer forwards in the first place.
  static const String source = '/source';

  /// How much room the images from each place take.
  static const String space = '/space';

  /// Takes the [YearBack] to show.
  static const String year = '/year';

  static Route<void> make(RouteSettings to) {
    Widget page(BuildContext _) => _page(to);
    // The moved images fly to Done, so it is there at once (C42).
    if (to.name == done && LensFlight.waiting) {
      return _AtOnce(settings: to, builder: page);
    }
    return MaterialPageRoute<void>(settings: to, builder: page);
  }

  static Widget _page(RouteSettings to) => switch (to.name) {
    permission => const PermissionScreen(),
    shelves => const ShelvesScreen(),
    review => switch (to.arguments) {
      final LookGroup only => ReviewScreen(shelf: Shelf.notSure, only: only),
      _ => ReviewScreen(shelf: to.arguments! as Shelf),
    },
    done => switch (to.arguments) {
      Moved(:final result, :final from, :final videos, :final more) =>
        DoneScreen(result: result, from: from, videos: videos, more: more),
      _ => DoneScreen(result: to.arguments! as BinResult),
    },
    everything => const ReviewScreen.everything(),
    videos => const VideosScreen(),
    screenshots => const ReviewScreen.screenshots(),
    posters => const ReviewScreen.posters(),
    alike => const ReviewScreen.alike(),
    blurred => const ReviewScreen.blurred(),
    news => const ReviewScreen.news(),
    bin => const BinScreen(),
    pro => const ProScreen(),
    settings => const SettingsScreen(),
    how => const HowScreen(),
    privacy => const PrivacyScreen(),
    source => const SourceScreen(),
    space => const SpaceScreen(),
    year => YearScreen(year: to.arguments! as YearBack),
    _ => WelcomeScreen(erased: to.arguments == true),
  };
}

/// Comes without its slide, and leaves as every page does.
class _AtOnce extends MaterialPageRoute<void> {
  _AtOnce({required super.builder, super.settings});

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => super.transitionDuration;
}
