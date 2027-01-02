#!/usr/bin/env bash
# Lets Xcode sign the iPhone app that GitHub has built, on the owner's Mac. It needs Xcode
# and nothing else, and uploads nothing. It comes in app-store.zip, next to the app.
# docs/input/launch/iphone_upload.md has every step.
# Usage: bash sign_app_store.sh
set -euo pipefail
cd "$(dirname "$0")/.."

stop() {
  printf '\nSTOPPED: %s\nNothing was uploaded, and there is no file for Apple.\n' "$1" >&2
  exit 1
}
[ "$(uname)" = Darwin ] || stop "This works only on a Mac."
[ -d archive ] || stop "This script works only inside the unpacked folder that it came in."
. tool/release_common.sh
# value <plist> <key>: prints nothing if the key is not there.
value() { /usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null || true; }

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
rm -rf finished

shopt -s nullglob
archives=(archive/*.xcarchive)
[ "${#archives[@]}" -eq 1 ] || stop "There should be one .xcarchive in the folder 'archive', not ${#archives[@]}. Download the zip again."
name="$(basename "${archives[0]}" .xcarchive)"

echo "1 of 3: Looking at Xcode and at the app that GitHub has built ..."
# Apple's small command line tools may stand in front of Xcode.
if ! xcodebuild -version >/dev/null 2>&1 && [ -d /Applications/Xcode.app ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
if ! xcode="$(xcodebuild -version 2>&1)"; then
  case "$xcode" in
    *icense*) stop "Xcode's licence is not agreed to yet. Open Xcode once, click Agree, wait until it is ready, then run the same line again." ;;
    *) stop "Xcode was not found in Applications. Install it as the guide says, open it once, then run the same line again." ;;
  esac
fi
xcodebuild -license check >/dev/null 2>&1 \
  || stop "Xcode's licence is not agreed to yet. Open Xcode once, click Agree, wait until it is ready, then run the same line again."
xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1 \
  || stop "Xcode is not ready yet. Open it once, let it install what it asks for, then run the same line again."
xcode_version="$(sed -n 's/^Xcode \([0-9.]*\).*/\1/p' <<<"$xcode")"
xcode_build="$(sed -n 's/^Build version //p' <<<"$xcode")"
# Apple's rule since 28 April 2026: developer.apple.com/news/upcoming-requirements
[ "${xcode_version%%.*}" -ge 26 ] || stop "This Xcode ($xcode_version) is too old. Apple takes apps only from Xcode 26 or later. Update it in the App Store."
# The build of a beta ends in a small letter, such as 18A5301v.
case "$xcode_build" in *[a-z]) stop "This Xcode ($xcode_version) is a beta. Apple does not take apps from it. Install Xcode from the App Store." ;; esac

shasum -a 256 -c --status SHA256SUMS 2>/dev/null \
  || stop "The app is not complete, or something in it was changed. Download the zip again."
# A browser and iCloud leave notes on files, and codesign refuses those.
archive="$work/app.xcarchive"
ditto --norsrc --noextattr --noqtn --noacl "${archives[0]}" "$archive"
built="$archive/Products/Applications/Runner.app"

# look <app>: the id, the version and the number have to be those of the folder's name.
look() {
  local plist="$1/Info.plist" found
  found="$(value "$plist" CFBundleIdentifier)"
  [ "$found" = "$app_id" ] || stop "The id of the app is ${found:-missing}, not $app_id."
  found="$(value "$plist" CFBundleShortVersionString)-$(value "$plist" CFBundleVersion)"
  [ "$found" = "${name##*iphone-}" ] || stop "The version and number are $found, not ${name##*iphone-}."
  [ -n "$(value "$plist" NSPhotoLibraryUsageDescription)" ] || stop "The sentence for the photo question is missing."
}
look "$built"
made_with="$(value "$built/Info.plist" DTXcode)"
[ "${made_with:-0}" -ge 2600 ] || stop "GitHub built this app with an Xcode that Apple no longer takes. Ask Claude for a new file."
case "$(value "$built/Info.plist" DTXcodeBuild)" in *[a-z]) stop "GitHub built this app with a beta of Xcode, which Apple does not take. Ask Claude for a new file." ;; esac
echo "    $app_id, version $(value "$built/Info.plist" CFBundleShortVersionString), number $(value "$built/Info.plist" CFBundleVersion). Your Xcode is $xcode_version."

echo
echo "2 of 3: Signing with your Apple account"
echo "Your Team ID has ten letters and digits. It is on https://developer.apple.com/account"
echo "under Membership details."
read -r -p "Team ID: " team || true
team="$(tr -d '[:space:]' <<<"${team:-}" | tr '[:lower:]' '[:upper:]')"
[[ "$team" =~ ^[A-Z0-9]{10}$ ]] || stop "That is not a Team ID. It has exactly ten letters and digits. Run the same line again."
cp tool/export_options.plist "$work/options.plist"
/usr/libexec/PlistBuddy -c "Add :teamID string $team" "$work/options.plist"
echo "Xcode works now. This can take some minutes. If the Mac asks whether codesign may"
echo "use a key, type the password of your Mac and click Always Allow."

if ! xcodebuild -exportArchive -archivePath "$archive" -exportPath "$work/signed" \
  -exportOptionsPlist "$work/options.plist" -allowProvisioningUpdates >"$work/log" 2>&1; then
  echo
  echo "Xcode said:"
  { grep -E '^(error|.* error):' "$work/log" || tail -15 "$work/log"; } | sort -u | cut -c1-400 | sed 's/^/    /'
  said() { grep -qiE "$1" "$work/log"; }
  if said 'No Accounts|No Account for Team|Unknown Apple ID|missing Xcode-(Username|Token)|session has expired|Unable to log in'; then
    stop "Xcode has no account for the team $team. Open Xcode > Settings > Apple Accounts, sign in with the Apple Account that pays for the membership, and look whether the Team ID is right. Then run the same line again."
  elif said 'PLA Update available|Program License Agreement|agreement'; then
    stop "Apple wants you to agree to something first. Open https://developer.apple.com/account, read and agree, then run the same line again."
  elif said 'Personal Team|not.*enrolled|no App Store Connect access'; then
    stop "This team may not send apps to the App Store. It is the free one, or Apple has not finished your membership yet."
  elif said 'cannot be registered|Failed Registering Bundle Identifier|not available'; then
    stop "Apple does not give the id $app_id to this team. Do not choose another id. Copy this text into the project conversation."
  elif said 'Cloud signing permission|No signing certificate|No profiles for|provisioning profile'; then
    stop "Apple gave this team no certificate or profile for the App Store. Look whether the membership is active and the Team ID is right. Otherwise copy this text into the project conversation."
  elif said 'Communication with Apple failed|offline|timed out|Could not connect|network'; then
    stop "Apple could not be reached. Look whether the Mac is online, then run the same line again."
  fi
  stop "Xcode could not sign the app. Copy this text into the project conversation, without your e-mail address."
fi

echo
echo "3 of 3: Looking whether the signature is right and nothing else has changed ..."
ipas=("$work"/signed/*.ipa)
[ "${#ipas[@]}" -eq 1 ] || stop "Xcode left no .ipa. Copy this text into the project conversation."
ditto -x -k "${ipas[0]}" "$work/ipa"
apps=("$work"/ipa/Payload/*.app)
[ "${#apps[@]}" -eq 1 ] || stop "There is no app in the .ipa."
signed="${apps[0]}"
look "$signed"
codesign --verify --deep --strict "$signed" 2>"$work/verify" || { cat "$work/verify"; stop "The signature is not right."; }

codesign -d --entitlements - --xml "$signed" >"$work/rights.plist" 2>/dev/null || true
[ "$(value "$work/rights.plist" application-identifier)" = "$team.$app_id" ] \
  || stop "The signature does not name your team and the app. Copy this text into the project conversation."
[ "$(value "$work/rights.plist" get-task-allow)" != true ] || stop "This signature is for trying the app, not for the App Store."
# Without this right Apple takes the file, but TestFlight cannot use it.
[ "$(value "$work/rights.plist" beta-reports-active)" = true ] \
  || stop "The signature is not one for TestFlight and the App Store. Copy this text into the project conversation."
[ -f "$signed/embedded.mobileprovision" ] || stop "Apple's profile is missing in the app."
# Apple's own command for this wants a keychain, and fails without saying why.
openssl smime -verify -noverify -inform DER -in "$signed/embedded.mobileprovision" -out "$work/profile.plist" 2>/dev/null \
  || security cms -D -i "$signed/embedded.mobileprovision" >"$work/profile.plist" 2>/dev/null \
  || stop "Apple's profile in the app could not be read. Copy this text into the project conversation."
[ "$(value "$work/profile.plist" Entitlements:application-identifier)" = "$team.$app_id" ] \
  || stop "Apple's profile in the app is for another app."
if [ -n "$(value "$work/profile.plist" ProvisionedDevices)$(value "$work/profile.plist" ProvisionsAllDevices)" ]; then
  stop "Apple's profile in the app is not one for the App Store."
fi

list() { (cd "$1" && find . -type f ! -path '*/_CodeSignature/*' ! -name embedded.mobileprovision | LC_ALL=C sort); }
# What a program does lies between its first section and its last segment. Before that is
# the table of contents, and in the last segment the names and the signature.
body() {
  local from to one="$work/one"
  # Some programs lie in a wrapper for several kinds of processor, which signing can rewrite.
  lipo "$1" -thin arm64 -output "$one" 2>/dev/null || cp "$1" "$one"
  read -r from to < <(otool -l "$one" | awk '
    $1 == "Section" { section = 1 }
    $1 == "cmd" { section = 0 }
    $1 == "segname" { segment = $2 }
    section && $1 == "offset" && $2 > 0 && (!from || $2 < from) { from = $2 }
    !section && $1 == "fileoff" && segment == "__LINKEDIT" { to = $2 }
    END { print from + 0, to + 0 }')
  [ "$from" -gt 0 ] && [ "$to" -gt "$from" ] || return 1
  head -c "$to" "$one" | tail -c "+$((from + 1))" | shasum -a 256
}
same() {
  local a="$built/$1" b="$signed/$1" x y
  cmp -s "$a" "$b" && return
  case "$1" in
    *.plist)
      x="$(plutil -convert xml1 -o - "$a")" && y="$(plutil -convert xml1 -o - "$b")" && [ "$x" = "$y" ]
      return ;;
  esac
  [ "$(lipo -archs "$a" 2>/dev/null)" = arm64 ] && [ "$(lipo -archs "$b" 2>/dev/null)" = arm64 ] || return 1
  x="$(body "$a")" && y="$(body "$b")" && [ "$x" = "$y" ]
}
list "$built" >"$work/before"
list "$signed" >"$work/after"
changed="$(diff "$work/before" "$work/after" | sed -n 's/^[<>] //p' || true)"
count=0
while IFS= read -r file; do
  count=$((count + 1))
  same "$file" || changed="$changed"$'\n'"$file"
done < <(LC_ALL=C comm -12 "$work/before" "$work/after")
if [ -n "$changed" ]; then
  sed '/^$/d; s/^/    /' <<<"$changed" | head -20
  stop "More than the signature has changed, in the files above. Copy this text into the project conversation."
fi
[ "$count" -gt 0 ] || stop "There is nothing in the app."
echo "    $count files are as GitHub built them. Only the signature is new."

finished="$PWD/finished/$name.ipa"
mkdir -p finished
cp "${ipas[0]}" "$finished"
echo
if [[ "$name" == rehearsal-* ]]; then
  echo "This was a rehearsal. Do not upload the file: $finished"
  exit 0
fi
cat <<TEXT
DONE. This is the file for Apple's Transporter app:

  $finished

It is signed for your team $team. Nothing was uploaded.
Keep the folder app-store: it makes crash reports of this version readable.
TEXT
# Shows the file in Finder. Nobody has to look for it.
if [ -t 1 ]; then open -R "$finished" || true; fi
