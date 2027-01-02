#!/usr/bin/env bash
# Builds the files for the stores. It uploads nothing. See tool/RELEASE.md.
# Usage: build_release.sh android|iphone [--unsigned] [--search-behind] [--rehearsal]
#
# android: a Play bundle signed with the key of make_release_key.sh.
# android --unsigned: the same bundle without a signature, packed with sign_upload.sh
#          into out/first-upload.zip. GitHub builds it, and the owner's Mac signs it.
# android --search-behind: a search goes on behind other apps. This is for the second upload,
#          docs/input/launch/second_upload.md. Unsigned, it is out/second-upload.zip.
# iphone:  an archive and an .ipa, signed by Xcode for the team in APPLE_TEAM_ID.
# iphone --unsigned: the archive without a signature, packed with sign_app_store.sh into
#          out/app-store.zip. GitHub builds it, and Xcode on the owner's Mac signs it.
# A rehearsal needs no real key and no Apple account. Its files are for checking only.
set -euo pipefail
cd "$(dirname "$0")/.."
. tool/release_common.sh
root="$PWD"

stop() { echo "::error::$1"; exit 1; }
phone="${1:-}"
case "$phone" in android | iphone) ;; *) stop "Say android or iphone." ;; esac
shift
rehearsal='' unsigned=''
for option in "$@"; do
  case "$option" in
    --rehearsal) rehearsal=1 ;;
    --unsigned) unsigned=1 ;;
    --search-behind) search_behind=yes ;;
    *) stop "Unknown option: $option" ;;
  esac
done
[ "$search_behind" = no ] || [ "$phone" = android ] || stop "Only android can search behind other apps."
upload=first-upload
[ "$search_behind" = no ] || upload=second-upload
[ "$phone" = android ] || upload=app-store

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
  local aab="$out/$name.aab"
  if [ -n "$unsigned" ]; then
    : # No key is needed here.
  elif [ -n "$rehearsal" ]; then
    # Not local: the trap runs after this function has ended.
    rehearsal_dir="$(mktemp -d)"
    trap 'rm -rf "$rehearsal_dir"' EXIT
    export RELEASE_KEY_DIR="$rehearsal_dir" RELEASE_KEY_PASSWORD="only-a-rehearsal"
    key="$rehearsal_dir/upload.jks"
    bash tool/make_release_key.sh >/dev/null
  fi
  if [ -z "$unsigned" ]; then
    [ -f "$key" ] || stop "There is no key at $key. Run: bash tool/make_release_key.sh"
    # Asked before the long build, so that a wrong password shows at once.
    open_key
  fi

  local behind=false
  [ "$search_behind" != yes ] || behind=true
  (cd apps/app && flutter pub get && flutter build appbundle "${build[@]}" -P searchBehind="$behind")
  cp apps/app/build/app/outputs/bundle/release/app-release.aab "$aab"
  # Gradle signed it with the public test key. Take that signature out.
  zip -qd "$aab" 'META-INF/MANIFEST.MF' 'META-INF/*.SF' 'META-INF/*.RSA'
  [ -n "$unsigned" ] || sign_bundle "$aab"
  python3 tool/check_bundle.py "$aab" "$app_id" "$version" "$number" "$gallery" "$search_behind"
  if [ -n "$unsigned" ]; then pack; else echo "Signed with the key $key_print"; fi
}

# Puts the unsigned bundle and all that signing needs into one zip. The folders are those
# of the repository, so the scripts run there as they are.
pack() {
  local folder="$root/out/$upload"
  rm -rf "$folder" "$folder.zip"
  mkdir -p "$folder/bundle" "$folder/brand" "$folder/tool"
  cp -R "$out/." "$folder/bundle/"
  cp brand/brand.json "$folder/brand/"
  cp tool/sign_upload.sh tool/make_release_key.sh tool/CheckUpload.java tool/test.keystore "$folder/tool/"
  # On the owner's Mac this line says which permissions belong in the bundle.
  sed "s/^search_behind=.*/search_behind=$search_behind/" tool/release_common.sh >"$folder/tool/release_common.sh"
  (cd "$root/out" && zip -qr "$upload.zip" "$upload")
}

# Puts the unsigned archive and all that signing needs into one zip, as pack does.
pack_iphone() {
  local folder="$root/out/$upload"
  rm -rf "$folder" "$folder.zip"
  mkdir -p "$folder/archive" "$folder/brand" "$folder/tool"
  ditto "$1" "$folder/archive/$name.xcarchive"
  cp -R "$out/dart-symbols" "$folder/archive/"
  cp brand/brand.json "$folder/brand/"
  cp tool/sign_app_store.sh tool/release_common.sh tool/export_options.plist "$folder/tool/"
  {
    echo "$(brand name) $version, number $number, for the App Store. Not signed yet."
    echo "Built from https://github.com/${GITHUB_REPOSITORY:-Priyanka15802/gallery-cleaner}/commit/$(git rev-parse HEAD)"
    echo "The steps: https://github.com/Priyanka15802/gallery-cleaner/blob/main/docs/input/launch/iphone_upload.md"
  } >"$folder/READ ME.txt"
  (cd "$folder" && find archive -type f -print0 | xargs -0 shasum -a 256 >SHA256SUMS)
  ditto -c -k --norsrc --keepParent "$folder" "$folder.zip"
  echo "$upload.zip: $(du -h "$folder.zip" | cut -f1)"
}

iphone() {
  local archive="$root/apps/app/build/ios/archive/Runner.xcarchive" app plist
  # Left over files of an earlier build must not pass for this one.
  rm -rf "$archive" apps/app/build/ios/ipa
  if [ -n "$rehearsal$unsigned" ]; then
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
  ! grep -rliE 'MLKit|GoogleDataTransport' "$app" || stop "ML Kit is in the iPhone build."
  if [ -n "$unsigned" ]; then pack_iphone "$archive"; return; fi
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
[ -z "$unsigned" ] || echo "Not signed yet. out/$upload.zip has it with the script that signs it."
if [ -n "$rehearsal" ]; then
  echo "This was a rehearsal. Do not upload these files."
else
  echo "Keep the whole folder: dart-symbols makes a crash report from this version readable."
  [ "$search_behind" = no ] || echo "A search goes on behind other apps in it. Google Play wants a declaration for that."
  echo "Before the first upload, go through 'Check first' in store/README.md. The app id can never change after it."
fi
