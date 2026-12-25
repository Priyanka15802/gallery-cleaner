# Shared by make_release_key.sh and build_release.sh. Works with the old bash of a Mac.

# brand <key>: one value from brand/brand.json.
brand() { sed -n "s/^ *\"$1\": *\"\([^\"]*\)\".*/\1/p" brand/brand.json; }

# find_java <tool>: prints the full path of keytool or jarsigner. A Mac has empty
# stand-ins with these names, so each one is tried first.
find_java() {
  local dir
  for dir in "${JAVA_HOME:-/none}/bin" \
    "/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin" \
    "$HOME/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin" \
    "$(dirname "$(command -v "$1" || echo /none/none)")"; do
    if "$dir/$1" -help >/dev/null 2>&1; then
      echo "$dir/$1"
      return
    fi
  done
  echo "Java was not found. Install Android Studio, which brings it, and try again." >&2
  return 1
}

# fingerprint: reads keytool's output and prints the certificate's SHA-256.
fingerprint() { sed -n 's/^.*SHA256: *\([0-9A-F:]*\).*$/\1/p' | head -1; }

app_id="$(brand appId)"
[ -n "$app_id" ] || { echo "brand/brand.json has no appId." >&2; exit 1; }
key_dir="${RELEASE_KEY_DIR:-$HOME/release-keys/$app_id}"
key="$key_dir/upload.jks"
key_alias=upload
