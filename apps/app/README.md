# The app

- Run it: `flutter run`. It uses the pretend gallery. Add `--dart-define=ENGINE=real` for the phone's own photos. Release builds are always real, unless they are built with `ENGINE=fake`.
- Walk the real app on an emulator: `bash apps/app/tool/walk_on_emulator.sh`, after `testdata/make_gallery.py`. GitHub does it every night. It deletes images, so never on a real phone.
- Words: `lib/l10n/app_en.arb` and `app_hi.arb`. `flutter pub get` turns them into Dart.
- Name and app id: `brand/brand.json`. After a change there, run `dart run tool/brand.dart`.
- Screens are in `lib/src/screens`, one file each, and `lib/src/routes.dart` joins them.
- Payments: `lib/src/store`. The pretend store is used with the pretend gallery. To try the real one, add `--dart-define=STORE=real`.
- iPhone payments without an Apple account: run `flutter build ios --simulator --debug --dart-define=STORE=real`, open `ios/Runner.xcworkspace` in Xcode and press Run. The scheme uses the local shop in `ios/Runner/Pro.storekit`. Debug > StoreKit in Xcode has refunds and purchases that wait for approval.
