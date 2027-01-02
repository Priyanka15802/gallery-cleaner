#!/usr/bin/env bash
# Walks the owner's way with app-store.zip on a Mac of GitHub, as far as it goes without an
# Apple account. First the real Xcode, which has to refuse, and the script has to say why in
# plain words. Then a stand-in for Apple signs the app without an account, so that the looks
# at the result are tried too, also with a result that is wrong.
# Usage: walk_app_store.sh <app-store.zip>
set -euo pipefail
zip="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
work="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "$work"' EXIT
fail() { echo "::error::$1"; exit 1; }
# A Mac takes a quarter of an hour to get here, so one fault does not hide the next ones.
faults=0
fault() { echo "::error::$1"; faults=$((faults + 1)); }
xcodebuild -version
folder="$work/Downloads/app-store"
team=ABCDE12345

unpack() {
  rm -rf "$work/Downloads"
  mkdir "$work/Downloads"
  # Safari unpacks a zip like this and marks each file as coming from the internet.
  ditto -x -k "$zip" "$work/Downloads"
  xattr -wr com.apple.quarantine "0083;00000000;Safari;" "$folder"
}

# walk <path in front> <typed line>: as a Mac without GitHub's tools and settings would.
walk() {
  mkdir -p "$work/home"
  printf '%s\n' "$2" | env -i HOME="$work/home" TMPDIR="$work" DEVELOPER_DIR="${developer-}" \
    FAKE="${fake:-}" PATH="${1:+$1:}/usr/bin:/bin:/usr/sbin:/sbin" \
    /bin/bash "$folder/tool/sign_app_store.sh" 2>&1 | tee "$work/said"
}
# refuse <words expected> <path in front> <typed line>
refuse() {
  echo "--- It has to stop: $1"
  if walk "$2" "$3"; then fault "It went on, although it had to stop: $1"; fi
  grep -qF "$1" "$work/said" || fault "It stopped for another reason than: $1"
  ! compgen -G "$folder/finished/*" >/dev/null || fault "It left a file that looks finished."
}
developer="$(xcode-select -p)"
[ -z "${DEVELOPER_DIR:-}" ] || developer="$DEVELOPER_DIR"

echo "--- The zip holds what the owner needs, and nothing secret"
unpack
[ "$(cd "$folder" && LC_ALL=C ls | tr '\n' ' ')" = "READ ME.txt SHA256SUMS archive brand tool " ] || fail "Something else is in the zip."
if find "$folder" \( -name '*.p12' -o -name '*.p8' -o -name '*.jks' -o -name '*.keystore' -o -name '*.pem' \
  -o -name '*.cer' -o -name '*.mobileprovision' -o -name '.env*' -o -name '.git*' \) | grep .; then
  fail "These do not belong in the zip."
fi

refuse "That is not a Team ID" "" "my team"
refuse "Xcode has no account for the team $team" "" "$team"

echo changed >>"$folder/archive/"*.xcarchive/Products/Applications/Runner.app/Info.plist
refuse "something in it was changed" "" "$team"
unpack

# The stand-in: xcodebuild as it is, except for what needs Apple.
mkdir "$work/fake"
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=Only for this walk" \
  -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null
app_id="$(sed -n 's/^ *"appId": *"\([^"]*\)".*/\1/p' "$folder/brand/brand.json")"
plist() { printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict>%s</dict></plist>\n' "$1"; }
rights="<key>application-identifier</key><string>$team.$app_id</string><key>beta-reports-active</key><true/><key>get-task-allow</key><false/>"
plist "$rights" >"$work/rights"
plist "${rights/<key>beta-reports-active<\/key><true\/>/}" >"$work/rights-without-beta"
plist "<key>Entitlements</key><dict>$rights</dict>" >"$work/profile"
plist "<key>Entitlements</key><dict>$rights</dict><key>ProvisionedDevices</key><array><string>one</string></array>" >"$work/profile-for-devices"
for one in profile profile-for-devices; do
  openssl smime -sign -nodetach -binary -outform DER -in "$work/$one" -out "$work/$one.cms" \
    -signer "$work/cert.pem" -inkey "$work/key.pem"
done
cat >"$work/fake/xcodebuild" <<STANDIN
#!/bin/bash
set -euo pipefail
work="$work"
STANDIN
cat >>"$work/fake/xcodebuild" <<'STANDIN'
case "$FAKE $1" in
  "old -version") printf 'Xcode 16.4\nBuild version 16F6\n'; exit ;;
  "beta -version") printf 'Xcode 27.2\nBuild version 18C5027d\n'; exit ;;
  "none -version") echo "xcode-select: error: tool 'xcodebuild' requires Xcode"; exit 1 ;;
esac
[ "$1" = -exportArchive ] || exec /usr/bin/xcodebuild "$@"
case "$FAKE" in
  agreement) echo "error: exportArchive PLA Update available: You currently don't have access to this membership resource."; exit 70 ;;
  strange) echo "error: exportArchive Something new"; exit 70 ;;
esac
[ "$2 $4 $6 $8" = "-archivePath -exportPath -exportOptionsPlist -allowProvisioningUpdates" ]
[ "$(/usr/libexec/PlistBuddy -c "Print :teamID" "$7")" = ABCDE12345 ]
rm -rf "$work/made"
mkdir -p "$work/made/Payload" "$5"
app="$work/made/Payload/Runner.app"
ditto "$3/Products/Applications/Runner.app" "$app"
rights="$work/rights" profile="$work/profile.cms"
case "$FAKE" in
  beta-right) rights="$work/rights-without-beta" ;;
  devices) profile="$work/profile-for-devices.cms" ;;
  number) /usr/libexec/PlistBuddy -c "Set :CFBundleVersion 1" "$app/Info.plist" ;;
  plist) /usr/libexec/PlistBuddy -c "Add :Another string key" "$app/Info.plist" ;;
  more) echo more >"$app/more.txt" ;;
  less) rm "$app/PrivacyInfo.xcprivacy" ;;
  # One byte in the middle of what the app does.
  code) printf '\xff' | dd of="$app/Frameworks/App.framework/App" bs=1 seek=2000000 conv=notrunc 2>/dev/null ;;
  # The same programs without their wrapper for several kinds of processor.
  thin) lipo "$app/Frameworks/App.framework/App" -thin arm64 -output "$work/thin"
    cat "$work/thin" >"$app/Frameworks/App.framework/App" ;;
  strip) xcrun strip -x "$app/Frameworks/App.framework/App" 2>/dev/null ;;
esac
cp "$profile" "$app/embedded.mobileprovision"
for part in "$app"/Frameworks/*; do codesign --force --sign - "$part" 2>/dev/null; done
codesign --force --sign - --entitlements "$rights" --generate-entitlement-der "$app" 2>/dev/null
[ "$FAKE" != broken ] || echo broken >>"$app/PrivacyInfo.xcprivacy"
ditto -c -k --keepParent "$work/made/Payload" "$5/Runner.ipa"
STANDIN
chmod +x "$work/fake/xcodebuild"

while IFS='|' read -r fake words <&3; do
  refuse "$words" "$work/fake" "$team"
done 3<<'CASES'
old|is too old
beta|is a beta
agreement|Apple wants you to agree
strange|Xcode could not sign the app
beta-right|not one for TestFlight
devices|not one for the App Store
number|The version and number are
plist|More than the signature has changed
more|More than the signature has changed
less|More than the signature has changed
code|More than the signature has changed
broken|The signature is not right
CASES
# Without any Xcode. GitHub's Macs have one under this name, which the script would find.
if [ ! -d /Applications/Xcode.app ]; then
  fake=none
  refuse "Xcode was not found" "$work/fake" "$team"
fi

# Xcode may take out the names of parts or the wrapper of a program. Neither changes what
# the app does.
for fake in strip thin good; do
  echo "--- It has to work: $fake"
  # Small letters and a space, as somebody may type or paste it.
  walk "$work/fake" " abcde12345 " || fault "It stopped, although everything was right ($fake)."
  [ "$(find "$folder" -path "*finished*.ipa" | wc -l)" -eq 1 ] || fault "There is no finished .ipa."
done
[ "$faults" -eq 0 ] || fail "$faults faults, in the lines above."
echo "Good: the whole way works up to Apple. Only a Mac with a paid Apple account can show the rest."
