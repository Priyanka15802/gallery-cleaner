#!/bin/bash
# The only build step of trial.xcodeproj. Xcode has made an empty app. This fills it with
# the finished one that GitHub built, gives it the id that is set in Xcode, and signs the
# frameworks inside. Xcode then signs the app itself.
set -euo pipefail
stop() { echo "error: $1"; exit 1; }

app="${TARGET_BUILD_DIR:?}/${WRAPPER_NAME:?}"
[ -f "$FINISHED_APP/Info.plist" ] \
  || stop "The finished app is not beside the project. Unpack iphone-trial.zip again and open trial.xcodeproj in that folder."

# Everything of an earlier build goes, except what Xcode puts in for signing.
find "$app" -mindepth 1 -maxdepth 1 ! -name embedded.mobileprovision ! -name _CodeSignature -exec rm -rf {} +
# A folder in iCloud or from a browser has notes of the Mac on its files, and codesign refuses those.
ditto --norsrc --noextattr --noqtn --noacl "$FINISHED_APP" "$app"
xattr -cr "$app"

# The id also stands in the name of the background task, and iOS wants both to agree.
plist="$app/Info.plist"
old="$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$plist")"
plutil -convert xml1 "$plist"
sed -i '' "s/<string>${old//./\\.}\([.<]\)/<string>${PRODUCT_BUNDLE_IDENTIFIER:?}\1/" "$plist"
plutil -convert binary1 "$plist"
[ "$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$plist")" = "$PRODUCT_BUNDLE_IDENTIFIER" ] \
  || stop "The id could not be set."

if [ "${CODE_SIGNING_ALLOWED:-YES}" = NO ]; then
  echo "Signing is switched off, so the frameworks stay as they are."
  exit 0
fi
[ -n "${EXPANDED_CODE_SIGN_IDENTITY:-}" ] || stop "No team is chosen yet. Choose yours under Signing & Capabilities."
for part in "$app"/Frameworks/*; do
  [ -e "$part" ] || continue
  codesign --force --sign "$EXPANDED_CODE_SIGN_IDENTITY" --timestamp=none --generate-entitlement-der "$part"
done
