# The app

- Run it: `flutter run`. It uses the pretend gallery, the same as `--dart-define=ENGINE=fake`.
- Words: `lib/l10n/app_en.arb` and `app_hi.arb`. `flutter pub get` turns them into Dart.
- Name and app id: `brand/brand.json`. After a change there, run `dart run tool/brand.dart`.
- Screens are in `lib/src/screens`, one file each, and `lib/src/routes.dart` joins them.
- Payments: `lib/src/store`. The pretend store is used with the pretend gallery. To try the real one, add `--dart-define=STORE=real`.
- iPhone payments without an Apple account: run `flutter build ios --simulator --debug --dart-define=STORE=real`, open `ios/Runner.xcworkspace` in Xcode and press Run. The scheme uses the local shop in `ios/Runner/Pro.storekit`. Debug > StoreKit in Xcode has refunds and purchases that wait for approval.
