#!/usr/bin/env bash
# Builds the files for the stores. It uploads nothing. See tool/RELEASE.md.
# Usage: build_release.sh android|iphone [--rehearsal]
#
# android: a Play bundle signed with the key of make_release_key.sh.
# iphone:  an archive and an .ipa, signed by Xcode for the team in APPLE_TEAM_ID.
# A rehearsal needs no real key and no Apple account. Its files are for checking only.
set -euo pipefail
cd "$(dirname "$0")/.."
. tool/release_common.sh
root="$PWD"

stop() { echo "::error::$1"; exit 1; }
phone="${1:-}"
case "$phone" in android | iphone) ;; *) stop "Say android or iphone." ;; esac
case "${2:-}" in
  "") rehearsal='' ;;
  --rehearsal) rehearsal=1 ;;
  *) stop "Unknown option: $2" ;;
esac

# The name comes from the app. The number grows with every merge, because the stores
# refuse a number they have seen before.
version="$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' apps/app/pubspec.yaml)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || stop "apps/app/pubspec.yaml has no version such as 1.0.0."
number="${BUILD_NUMBER:-$(git rev-list --count HEAD)}"
[[ "$number" =~ ^[1-9][0-9]*$ ]] || stop "The build number must be a whole number, not $number."

defines=()
gallery=none
if grep -qE '^  engine:' apps/app/pubspec.yaml; then
  defines=(--dart-define=ENGINE=real --dart-define=STORE=real)
  # Videos have their own permission, which belongs in the app once it shows them (B18).
  gallery=images
  ! grep -rqw VideoApi apps/app/lib || gallery=videos
elif [ -n "$rehearsal" ]; then
  echo "The app still has the pretend gallery (task B8), so this rehearsal does too."
else
  stop "The app still has the pretend gallery. Finish task B8 first."
fi

if [ -z "$rehearsal" ]; then
  [ -z "$(git status --porcelain)" ] || stop "There are changes that are not on main. Put them away first."
  [ "$(git rev-parse --is-shallow-repository)" = false ] || stop "This copy has no full history. Run: git fetch --unshallow"
  git fetch -q origin main
  git merge-base --is-ancestor HEAD origin/main || stop "This is not a version from main."
fi

name="$phone-$version-$number"
[ -z "$rehearsal" ] || name="rehearsal-$name"
out="$root/out/release/$name"
rm -rf "$out"
mkdir -p "$out/dart-symbols"
# No --obfuscate: Android finds the festival check by the name of its Dart file.
build=(--release --build-name="$version" --build-number="$number" --split-debug-info="$out/dart-symbols")
build+=(${defines[@]+"${defines[@]}"})

android() {
  local keytool jarsigner wanted signed verified test_print aab="$out/$name.aab"
  keytool="$(find_java keytool)"
  jarsigner="$(find_java jarsigner)"
  if [ -n "$rehearsal" ]; then
    # Not local: the trap runs after this function has ended.
    rehearsal_dir="$(mktemp -d)"
    trap 'rm -rf "$rehearsal_dir"' EXIT
    export RELEASE_KEY_DIR="$rehearsal_dir" RELEASE_KEY_PASSWORD="only-a-rehearsal"
    key="$rehearsal_dir/upload.jks"
    bash tool/make_release_key.sh >/dev/null
  fi
  [ -f "$key" ] || stop "There is no key at $key. Run: bash tool/make_release_key.sh"
  if [ -z "${RELEASE_KEY_PASSWORD:-}" ]; then
    read -r -s -p "Password of the release key: " RELEASE_KEY_PASSWORD; echo
  fi
  export RELEASE_KEY_PASSWORD
  # Asked before the long build, so that a wrong password shows at once.
  wanted="$("$keytool" -list -v -keystore "$key" -alias "$key_alias" -storepass:env RELEASE_KEY_PASSWORD 2>/dev/null | fingerprint)" \
    || stop "The key could not be opened. Is the password right?"
  [ -n "$wanted" ] || stop "The key could not be read."
  test_print="$("$keytool" -list -v -keystore tool/test.keystore -storepass android 2>/dev/null | fingerprint)"
  [ "$wanted" != "$test_print" ] || stop "This is the public test key."

  (cd apps/app && flutter pub get && flutter build appbundle "${build[@]}")
  cp apps/app/build/app/outputs/bundle/release/app-release.aab "$aab"
  # Gradle signed it with the public test key. Take that signature out and put ours in.
  zip -qd "$aab" 'META-INF/MANIFEST.MF' 'META-INF/*.SF' 'META-INF/*.RSA'
  "$jarsigner" -keystore "$key" -storepass:env RELEASE_KEY_PASSWORD \
    -sigalg SHA256withRSA -digestalg SHA-256 "$aab" "$key_alias" >/dev/null
  verified="$("$jarsigner" -verify "$aab")"
  [[ "$verified" == *"jar verified"* ]] || stop "The signature is not right."
  signed="$("$keytool" -printcert -jarfile "$aab" | fingerprint)"
  [ "$signed" = "$wanted" ] || stop "The bundle is signed with another key."
  python3 tool/check_bundle.py "$aab" "$app_id" "$version" "$number" "$gallery"
  echo "Signed with the key $signed"
}

iphone() {
  local archive="$root/apps/app/build/ios/archive/Runner.xcarchive" app plist
  # Left over files of an earlier build must not pass for this one.
  rm -rf "$archive" apps/app/build/ios/ipa
  if [ -n "$rehearsal" ]; then
    build+=(--no-codesign)
  else
    [[ "${APPLE_TEAM_ID:-}" =~ ^[A-Z0-9]{10}$ ]] \
      || stop "Set APPLE_TEAM_ID to the ten letters and digits of your team, from developer.apple.com/account."
    export FLUTTER_XCODE_DEVELOPMENT_TEAM="$APPLE_TEAM_ID"
    build+=(--export-options-plist="$root/tool/export_options.plist")
  fi
  (cd apps/app && flutter pub get && flutter build ipa "${build[@]}")

  app="$archive/Products/Applications/Runner.app"
  plist="$app/Info.plist"
  [ -f "$plist" ] || stop "There is no archive."
  expect() {
    local found
    found="$(/usr/libexec/PlistBuddy -c "Print :$1" "$plist" 2>/dev/null || true)"
    [ "$found" = "$2" ] || stop "$1 is ${found:-missing}, not $2."
  }
  expect CFBundleIdentifier "$app_id"
  expect CFBundleShortVersionString "$version"
  expect CFBundleVersion "$number"
  if ! /usr/libexec/PlistBuddy -c "Print :NSPhotoLibraryUsageDescription" "$plist" >/dev/null 2>&1; then
    # Without this sentence the app closes when it asks for photos.
    [ -n "$rehearsal" ] || stop "The sentence for the photo question is missing (task B8)."
    echo "Still missing: the sentence for the photo question (task B8)."
  fi
  # Each program needs the symbol file with the same id, or crash reports stay unreadable.
  local binary ids
  ids="$(dwarfdump --uuid "$archive"/dSYMs/*.dSYM | awk '{print $2}')"
  for binary in "$app/Runner" "$app/Frameworks/App.framework/App" "$app/Frameworks/Flutter.framework/Flutter"; do
    grep -qF "$(dwarfdump --uuid "$binary" | awk '{print $2; exit}')" <<<"$ids" \
      || stop "The symbols of $(basename "$binary") are missing."
  done
  ditto -c -k --keepParent "$archive" "$out/$name.xcarchive.zip"
  if [ -z "$rehearsal" ]; then
    # Flutter calls it a success even when the .ipa could not be made.
    local ipa
    ipa="$(find apps/app/build/ios/ipa -name '*.ipa' 2>/dev/null | head -1)"
    [ -n "$ipa" ] || stop "Xcode could not make the .ipa. The reason is in the lines above."
    cp "$ipa" "$out/$name.ipa"
  fi
  echo "Good: the id, the version and the symbols are right."
}

"$phone"
echo "Ready in out/release/$name"
if [ -n "$rehearsal" ]; then
  echo "This was a rehearsal. Do not upload these files."
else
  echo "Keep the whole folder: dart-symbols makes a crash report from this version readable."
  echo "Before the first upload, go through 'Check first' in store/README.md. The app id can never change after it."
fi
