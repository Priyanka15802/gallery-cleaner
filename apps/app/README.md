# The app

- Run it: `flutter run`. It uses the pretend gallery, the same as `--dart-define=ENGINE=fake`.
- Words: `lib/l10n/app_en.arb` and `app_hi.arb`. `flutter pub get` turns them into Dart.
- Name and app id: `brand/brand.json`. After a change there, run `dart run tool/brand.dart`.
- Screens are in `lib/src/screens`, one file each, and `lib/src/routes.dart` joins them.
