#!/usr/bin/env bash
# Tries iphone-trial.zip on a Mac of GitHub, as far as it goes without an Apple account:
# the project builds with signing switched off and holds the finished apps unchanged except
# for the id, and with a signature that needs no account every part is signed rightly.
# Usage: walk_trial.sh <iphone-trial.zip>
set -euo pipefail
zip="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail() { echo "::error::$1"; exit 1; }
xcodebuild -version

# Safari unpacks a zip like this and marks each file as coming from the internet.
mkdir "$work/Downloads"
ditto -x -k "$zip" "$work/Downloads"
folder="$work/Downloads/iphone-trial"
xattr -wr com.apple.quarantine "0083;00000000;Safari;" "$folder"
# What a folder in iCloud adds, and codesign refuses.
xattr -w com.example.note "from a Mac" "$folder/app/Runner.app/Info.plist"

# build <scheme> <where> <setting>...
build() {
  local scheme="$1" where="$2"
  shift 2
  xcodebuild build -quiet -project "$folder/trial.xcodeproj" -scheme "$scheme" \
    -destination "generic/platform=iOS" -derivedDataPath "$work/$where" "$@" \
    || fail "$scheme could not be built ($where)."
}

schemes="$(xcodebuild -list -json -project "$folder/trial.xcodeproj" \
  | python3 -c 'import json, sys; print("\n".join(json.load(sys.stdin)["project"]["schemes"]))')"
[ "$(wc -l <<<"$schemes")" -eq 2 ] || fail "The project should offer two apps, not: $schemes"

while IFS= read -r scheme <&3; do
  finished="$(xcodebuild -showBuildSettings -json -project "$folder/trial.xcodeproj" -scheme "$scheme" 2>/dev/null \
    | python3 -c 'import json, sys; print(json.load(sys.stdin)[0]["buildSettings"]["FINISHED_APP"])')"

  echo "--- $scheme, signing switched off, twice, as after a second click on Run"
  for _ in 1 2; do build "$scheme" unsigned CODE_SIGNING_ALLOWED=NO; done
  python3 - "$finished" "$work/unsigned/Build/Products/Release-iphoneos/$scheme.app" <<'PYTHON'
import pathlib, plistlib, sys

def files(app):
    return {str(f.relative_to(app)): f for f in pathlib.Path(app).rglob("*") if f.is_file()}

before, after = files(sys.argv[1]), files(sys.argv[2])
wrong = sorted(before.keys() ^ after.keys())
wrong += [n for n in before.keys() & after.keys()
          if n != "Info.plist" and before[n].read_bytes() != after[n].read_bytes()]
if wrong:
    sys.exit("::error::These differ from the finished app: " + ", ".join(wrong[:20]))
old, new = (plistlib.loads(f["Info.plist"].read_bytes()) for f in (before, after))
old_id, new_id = old["CFBundleIdentifier"], new["CFBundleIdentifier"]
if ".trial" not in new_id:
    sys.exit(f"::error::The id is {new_id}, which could take the real one.")
def renamed(value):
    if isinstance(value, dict): return {k: renamed(v) for k, v in value.items()}
    if isinstance(value, list): return [renamed(v) for v in value]
    if isinstance(value, str) and (value == old_id or value.startswith(old_id + ".")):
        return new_id + value[len(old_id):]
    return value
if renamed(old) != new:
    sys.exit("::error::More than the id has changed in Info.plist.")
tasks = new.get("BGTaskSchedulerPermittedIdentifiers")
if tasks != [new_id + ".finish-search"]:
    sys.exit(f"::error::The background task is called {tasks}.")
print(f"Good: {len(before)} files, unchanged except for the id {old_id}, now {new_id}.")
PYTHON

  echo "--- $scheme, another id typed in Xcode, and signed without an account, twice"
  for _ in 1 2; do
    build "$scheme" signed CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual AD_HOC_CODE_SIGNING_ALLOWED=YES \
      PRODUCT_BUNDLE_IDENTIFIER=org.example.another
    app="$work/signed/Build/Products/Release-iphoneos/$scheme.app"
    codesign --verify --deep --strict --verbose=2 "$app" || fail "The signature of $scheme is not right."
    codesign -d --verbose=2 "$app" 2>&1 | grep -qx "Identifier=org.example.another" || fail "The signature has another id."
    for part in "$app"/Frameworks/*; do codesign --verify --strict "$part" || fail "$part is not signed."; done
  done
done 3<<<"$schemes"
echo "Good: both apps can be signed. Only a Mac with an Apple Account can show the rest."
