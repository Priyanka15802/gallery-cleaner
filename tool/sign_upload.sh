#!/usr/bin/env bash
# Signs the bundle that GitHub has built, on the owner's Mac. It needs Java and nothing
# else, and uploads nothing. It comes in first-upload.zip and
# second-upload.zip, next to the bundle. docs/input/launch/first_upload.md has every step.
# Usage: bash sign_upload.sh [--rehearsal]
# A rehearsal also takes a bundle that GitHub did not build from main.
set -euo pipefail
cd "$(dirname "$0")/.."

stop() {
  printf '\nSTOPPED: %s\nNothing was signed.\n' "$1" >&2
  exit 1
}
[ -d bundle ] || stop "This script works only inside the unpacked folder that it came in."
. tool/release_common.sh
case "${1:-}" in
  "") rehearsal='' ;;
  --rehearsal) rehearsal=--rehearsal ;;
  *) stop "Unknown option: $1" ;;
esac

shopt -s nullglob
bundles=(bundle/*.aab)
[ "${#bundles[@]}" -eq 1 ] || stop "There should be one .aab file in the folder 'bundle', not ${#bundles[@]}. Download the zip again."
bundle="${bundles[0]}"
name="$(basename "$bundle" .aab)"

java="$(find_java java)" || stop "Java is missing. Install it as step 1 of the guide says, then run the same line again."
java_version="$("$java" -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p' | head -1)"
[ "${java_version:-0}" -ge 17 ] || stop "This Java is too old. Install it as step 1 of the guide says, then run the same line again."
find_java jarsigner >/dev/null 2>&1 || stop "This Java cannot sign. Install the JDK, not the JRE."

echo "1 of 3: Looking at the file that GitHub has built ..."
repository=Priyanka15802/gallery-cleaner
check() { "$java" tool/CheckUpload.java "$bundle" "$app_id" "$repository" "$search_behind" ${rehearsal:+"$rehearsal"}; }
result=0
check || result=$?
if [ "$result" -eq 3 ]; then
  cat <<TEXT

GitHub needs a token from you for this. It can only look, and it ends after a day:
  1. Open this page and sign in:
     https://github.com/settings/personal-access-tokens/new?name=Sign+the+app&expires_in=1&actions=read
  2. Under "Repository access" choose "Only select repositories", then ${repository#*/}.
  3. Click "Generate token" and copy it.
Paste it here and press Return. The screen shows nothing. That is right.
TEXT
  # It stays in this window's memory. Nothing writes it down or prints it.
  read -r -s -p "Token: " token || true
  echo
  [[ "${token:-}" =~ ^[A-Za-z0-9_.-]+$ ]] || stop "That is not a token from GitHub. Run the same line again."
  result=0
  GH_TOKEN="$token" check || result=$?
  unset token
  [ "$result" -ne 3 ] || stop "The token does not fit. Run the same line again and make a new one as the steps say."
fi
[ "$result" -eq 0 ] || stop "This file must not be signed. The reason is in the line above."

echo
if [ -f "$key" ]; then
  echo "2 of 3: Your key is there: $key"
else
  echo "2 of 3: There is no key yet, so one is made now."
  echo "While you type a password, the screen shows nothing. That is right."
  bash tool/make_release_key.sh || stop "There is no key yet. The reason is in the line above. Run the same line again."
fi

echo
echo "3 of 3: Signing. This needs the password of your key once more."
open_key
finished="$PWD/finished/$name"
rm -rf "$finished"
mkdir -p "$finished"
# Under another name until the signature was checked, so that no half-done file looks ready.
cp "$bundle" "$finished/not-ready.zip"
sign_bundle "$finished/not-ready.zip"
mv "$finished/not-ready.zip" "$finished/$name.aab"
[ ! -d bundle/dart-symbols ] || cp -R bundle/dart-symbols "$finished/"

echo
if [ -n "$rehearsal" ]; then
  echo "This was a rehearsal. Do not upload the file: $finished/$name.aab"
  exit 0
fi
cat <<TEXT
DONE. This is the file for Google Play:

  $finished/$name.aab

It is signed with your key, whose fingerprint is
  $key_print
Nothing was uploaded. Keep the folder of this file: it makes crash reports readable.
TEXT
# Shows the file in Finder. Nobody has to look for it.
if [ -t 1 ] && [ "$(uname)" = Darwin ]; then open -R "$finished/$name.aab" || true; fi
