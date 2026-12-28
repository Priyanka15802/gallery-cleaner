#!/usr/bin/env bash
# Walks the owner's way from the downloaded zip to a signed bundle, with a key that is thrown
# away. GitHub runs it on Linux before it hands the bundle out, and on a Mac of its own. Then Google's bundletool has to accept the result.
# Usage: walk_upload.sh <first-upload.zip or second-upload.zip> [--rehearsal]
set -euo pipefail
zip="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
rehearsal="${2:-}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail() { echo "::error::$1"; exit 1; }
tools="$(cd "$(dirname "$0")" && pwd)"
# first-upload or second-upload. The folder inside has the same name.
folder="$(basename "$zip" .zip)"

unpack() {
  rm -rf "$work/Downloads"
  mkdir -p "$work/Downloads"
  # Safari unpacks a zip with ditto, which only a Mac has.
  if command -v ditto >/dev/null; then ditto -x -k "$zip" "$work/Downloads"; else unzip -q "$zip" -d "$work/Downloads"; fi
}

# sign <option> <line typed>...: runs the script as a fresh Mac would, without the tools
# and settings that GitHub adds to its own. Java comes from the system's own place,
# which only a Mac has.
sign() {
  local option="$1" java=()
  shift
  [ "$(uname)" = Darwin ] || java=(JAVA_HOME="$JAVA_HOME")
  printf '%s\n' "$@" | env -i HOME="$work/home" PATH=/usr/bin:/bin:/usr/sbin:/sbin GH_TOKEN="${GH_TOKEN:-}" \
    ${java[@]+"${java[@]}"} \
    /bin/bash "$work/Downloads/$folder/tool/sign_upload.sh" ${option:+"$option"} 2>&1 | tee "$work/said"
}

# refuse <words expected> <option> <line typed>...: the script has to stop and say why.
refuse() {
  local why="$1"
  shift
  echo "--- It has to stop: $why"
  if sign "$@"; then fail "It went on, although it had to stop: $why"; fi
  grep -qF "$why" "$work/said" || fail "It stopped for another reason than: $why"
  ! compgen -G "$work/Downloads/$folder/finished/*/*.aab" >/dev/null || fail "It left a file that looks finished."
}

mkdir -p "$work/home"
password=only-for-this-walk

unpack
if [ -n "$rehearsal" ]; then
  refuse "not from main" "" "$password" "$password" "$password"
fi
refuse "The two are different" "$rehearsal" "$password" something-else-1

echo "--- The script knows whether this app may search behind other apps"
common="$work/Downloads/$folder/tool/release_common.sh"
cp "$common" "$work/common"
if [ "$folder" = second-upload ]; then
  grep -qx search_behind=yes "$common" || fail "The second upload should have the search behind other apps."
  sed 's/^search_behind=yes$/search_behind=no/' "$work/common" >"$common"
  refuse "which Google Play does not know of yet" "$rehearsal" "$password"
else
  grep -qx search_behind=no "$common" || fail "The first upload should not have the search behind other apps."
  sed 's/^search_behind=no$/search_behind=yes/' "$work/common" >"$common"
  refuse "cannot search behind other apps" "$rehearsal" "$password"
fi
cp "$work/common" "$common"

# Asked without a name, GitHub may refuse this machine for the many others that share its
# address. So the walk always gives the token, and asks for a repository that is not there:
# a private one looks the same to somebody who may not see it.
if [ -n "${GH_TOKEN:-}" ]; then
  echo "--- Once the code is private, GitHub wants a token"
  script="$work/Downloads/$folder/tool/sign_upload.sh"
  cp "$script" "$work/script"
  sed 's|^repository=.*|repository=Priyanka15802/not-there|' "$work/script" >"$script"
  refuse "That is not a token" "$rehearsal" ""
  refuse "The token does not fit" "$rehearsal" "$GH_TOKEN"
  # Now the token that is typed may see the code. The passwords come after it.
  sed 's|^repository=.*|repository=Priyanka15802/not-there|
    s|^  GH_TOKEN="$token" check|  repository=Priyanka15802/gallery-cleaner; GH_TOKEN="$token" check|' "$work/script" >"$script"
  refuse "The two are different" "$rehearsal" "$GH_TOKEN" "$password" something-else-1
  ! grep -rqF "$GH_TOKEN" "$work" || fail "The token was printed or written down."
  cp "$work/script" "$script"
fi

echo "--- The first time: a key is made, and the bundle is signed"
sign "$rehearsal" "$password" "$password" "$password" || fail "The first upload could not be signed."
signed="$(find "$work/Downloads/$folder/finished" -name '*.aab')"
cp "$signed" "$work/signed.aab"
before="$(find "$work/home" -name upload.jks -exec shasum {} +)"
[ -n "$before" ] || fail "There is no key."

unpack
refuse "Is the password right?" "$rehearsal" a-wrong-password
echo "--- The second time: the same key is used again"
sign "$rehearsal" "$password" || fail "The second upload could not be signed."
[ "$before" = "$(find "$work/home" -name upload.jks -exec shasum {} +)" ] || fail "The key was changed."

unpack
echo changed >"$work/changed"
(cd "$work" && zip -q "$(find "$work/Downloads/$folder/bundle" -name '*.aab')" changed)
refuse "GitHub does not know this file" "$rehearsal" "$password"

echo "--- Google's bundletool"
bundletool="$(bash "$tools/bundletool.sh")"
java -jar "$bundletool" validate --bundle="$work/signed.aab" >/dev/null
java -jar "$bundletool" build-apks --bundle="$work/signed.aab" --output="$work/app.apks"
echo "Good: the whole way works, and bundletool accepts the bundle."
