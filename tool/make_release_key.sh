#!/usr/bin/env bash
# Makes the real key that signs the Android app for Google Play. The owner runs it
# once, on the Mac. The key stays in the owner's home folder, never in this repository.
# Usage: bash tool/make_release_key.sh
set -euo pipefail
cd "$(dirname "$0")/.."
. tool/release_common.sh

if [ -e "$key" ]; then
  echo "There is already a key at $key. Nothing was changed."
  exit 1
fi
keytool="$(find_java keytool)"
umask 077
mkdir -p "$key_dir"
if git -C "$key_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "$key_dir is inside a git repository. The key must stay outside. Nothing was made."
  exit 1
fi

if [ -z "${RELEASE_KEY_PASSWORD:-}" ]; then
  echo "Choose a password for the key, at least 12 characters. Save it in your password manager now."
  read -r -s -p "Password: " RELEASE_KEY_PASSWORD; echo
  read -r -s -p "The same again: " again; echo
  [ "$RELEASE_KEY_PASSWORD" = "$again" ] || { echo "The two are different. Nothing was made."; exit 1; }
fi
[ "${#RELEASE_KEY_PASSWORD}" -ge 12 ] || { echo "That is shorter than 12 characters. Nothing was made."; exit 1; }
export RELEASE_KEY_PASSWORD

# Valid for about 30 years. Google Play asks for at least 25.
"$keytool" -genkeypair -keystore "$key" -storetype PKCS12 -alias "$key_alias" \
  -keyalg RSA -keysize 4096 -validity 11000 -dname "CN=$app_id upload key" \
  -storepass:env RELEASE_KEY_PASSWORD -keypass:env RELEASE_KEY_PASSWORD

print="$("$keytool" -list -v -keystore "$key" -alias "$key_alias" -storepass:env RELEASE_KEY_PASSWORD | fingerprint)"
[ -n "$print" ] || { echo "The key could not be read back."; exit 1; }
cat <<TEXT

The key is ready: $key
Its fingerprint (SHA-256, not secret): $print

Do these two things now:
1. Copy the file to a second safe place, such as a USB stick or the files of your password manager.
2. Check that the password is saved. Nobody can read it back from the key.

Never send the file or the password to anyone, in a chat or an email either, and never put them in the repository.
TEXT
