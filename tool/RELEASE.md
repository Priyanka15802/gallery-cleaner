# Release builds

For the owner, on the Mac. These scripts only write files. They upload nothing. Before the first upload, go through "Check first" in `store/README.md`: the app id can never change after it.

## Without Flutter on the Mac

`upload.yml` builds the bundle for Google Play from `main` with every check of `build_release.sh`, leaves it unsigned, and puts `first-upload.zip` on the page [`first-upload`](https://github.com/Priyanka15802/gallery-cleaner/releases/tag/first-upload). It runs with every nightly build and by hand. The Mac needs only Java. `sign_upload.sh`, inside the zip, looks at the bundle, asks GitHub whether a run on `main` built exactly this file (with a token that the owner pastes, once the repository is private), makes the key if there is none, and signs. The owner's guide is `docs/input/launch/first_upload.md`.

Started by hand with `search_behind`, `upload.yml` makes `second-upload.zip` instead, on the page `second-upload`: the bundle in which a search goes on behind other apps. It first tries the apps out of that bundle on Android 14 and 16. The guide is `docs/input/launch/second_upload.md`.

For the iPhone, `app_store.yml`, started by hand and by nothing else, builds the archive from `main` without a signature and puts `app-store.zip` on the page `app-store`. `sign_app_store.sh`, inside the zip, asks for the Team ID, lets Xcode on the owner's Mac sign, and checks that nothing but the signature is new. The guide is `docs/input/launch/iphone_upload.md`.

The rest of this page is the way with Flutter on the Mac. Both ways to Google use the same key.

## Once

Run `bash tool/make_release_key.sh`. It asks for a password and puts the key in `release-keys` in your home folder. Copy the key to a second safe place and save the password. If you ever lose it, Google can accept a new one, as long as Play App Signing is on, which is the rule for new apps.

## For each release

Get the newest `main`, then:

| For | Run | Result, in `out/release/` |
| --- | --- | --- |
| Google Play | `bash tool/build_release.sh android` | A signed `.aab` |
| App Store | `APPLE_TEAM_ID=XXXXXXXXXX bash tool/build_release.sh iphone` | An `.ipa` for Apple's Transporter app, and the archive |

The iPhone build needs the paid Apple account, signed in under Xcode > Settings > Accounts.

- **Version:** the name, such as 1.0.0, is in `apps/app/pubspec.yaml` (Track B). The number is the count of changes on `main`, so it always grows. To upload twice from the same version, set a higher number: `BUILD_NUMBER=120 bash tool/build_release.sh android`. Later releases need a higher number than that one too.
- **Symbols:** they make crash reports readable. Those for Android are inside the `.aab`, and those for the iPhone inside the `.ipa` and the archive. `dart-symbols` is for `flutter symbolize`. Keep the folder of every version you publish.
- **A search behind other apps** is in the test builds and not in the store bundle, because Google wants a declaration for it first. When it is time: `bash tool/build_release.sh android --search-behind`, and fill in Play Console > App content > Foreground service permissions. Type: data sync, use: local processing, other. It asks what the search does, what happens when it is interrupted, and for a link to a video that shows a person tapping Start, leaving the app, the notification, and Stop. [Google's page](https://support.google.com/googleplay/android-developer/answer/13392821).
- **What stops the build:** the pretend gallery, changes that are not on `main`, internet permission, the advertising ID, other photo permissions than the store forms name, permissions for work behind other apps without `--search-behind`, a target below Android 16, libraries that do not fit 16 KB memory pages, a wrong id or version, missing symbols, or the public test key.

GitHub rehearses both with `--rehearsal`: `release.yml` for Android, `iphone.yml` for the iPhone. A rehearsal uses a key that is thrown away, and no Apple account.
