# Shared by make_release_key.sh, build_release.sh and sign_upload.sh. Works with the
# old bash of a Mac.

# brand <key>: one value from brand/brand.json.
brand() { sed -n "s/^ *\"$1\": *\"\([^\"]*\)\".*/\1/p" brand/brand.json; }

# find_java <tool>: prints the full path of java, keytool or jarsigner. A Mac has empty
# stand-ins with these names, so each one is tried first.
find_java() {
  local dir
  for dir in "${JAVA_HOME:-/none}/bin" \
    "$(/usr/libexec/java_home -v 17+ 2>/dev/null || echo /none)/bin" \
    "/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin" \
    "$HOME/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin" \
    "$(dirname "$(command -v "$1" || echo /none/none)")"; do
    if "$dir/$1" -help >/dev/null 2>&1; then
      echo "$dir/$1"
      return
    fi
  done
  echo "Java was not found. Install it as docs/input/launch/first_upload.md says, or install" >&2
  echo "Android Studio, which brings it, and try again." >&2
  return 1
}

# fingerprint: reads keytool's output and prints the certificate's SHA-256.
fingerprint() { sed -n 's/^.*SHA256: *\([0-9A-F:]*\).*$/\1/p' | head -1; }

# open_key: asks for the password if RELEASE_KEY_PASSWORD has none, opens the key and
# puts its fingerprint into key_print. Uses stop, which the calling script brings.
open_key() {
  local keytool test_print
  keytool="$(find_java keytool)"
  if [ -z "${RELEASE_KEY_PASSWORD:-}" ]; then
    read -r -s -p "Password of the release key: " RELEASE_KEY_PASSWORD; echo
  fi
  export RELEASE_KEY_PASSWORD
  key_print="$("$keytool" -list -v -keystore "$key" -alias "$key_alias" -storepass:env RELEASE_KEY_PASSWORD 2>/dev/null | fingerprint)" \
    || stop "The key could not be opened. Is the password right?"
  [ -n "$key_print" ] || stop "The key could not be read."
  test_print="$("$keytool" -list -v -keystore tool/test.keystore -storepass android 2>/dev/null | fingerprint)"
  [ -n "$test_print" ] || stop "tool/test.keystore could not be read."
  [ "$key_print" != "$test_print" ] || stop "This is the public test key."
}

# sign_bundle <file.aab>: signs an unsigned bundle with the key of open_key and looks again.
sign_bundle() {
  local jarsigner verified signed
  jarsigner="$(find_java jarsigner)"
  "$jarsigner" -keystore "$key" -storepass:env RELEASE_KEY_PASSWORD \
    -sigalg SHA256withRSA -digestalg SHA-256 "$1" "$key_alias" >/dev/null
  verified="$("$jarsigner" -verify "$1")"
  [[ "$verified" == *"jar verified"* ]] || stop "The signature is not right."
  signed="$("$(find_java keytool)" -printcert -jarfile "$1" | fingerprint)"
  [ "$signed" = "$key_print" ] || stop "The bundle is signed with another key."
}

# Whether a search goes on behind other apps in the bundle for Google Play (A43): yes or no.
# Google wants a declaration and a video for it first: Play Console > App content >
# Foreground service permissions. So the first upload is without it. The second one gets it from
# `build_release.sh android --search-behind`, which also changes this line in its zip.
search_behind=no

app_id="$(brand appId)"
[ -n "$app_id" ] || { echo "brand/brand.json has no appId." >&2; exit 1; }
key_dir="${RELEASE_KEY_DIR:-$HOME/release-keys/$app_id}"
key="$key_dir/upload.jks"
key_alias=upload
