#!/usr/bin/env bash
# Builds one version of the app for update_on_emulator.sh, as the store gets it.
# Usage: build_for_update.sh which <uploaded|newest>   prints its commit and its Flutter
#        build_for_update.sh <uploaded|newest|today>   leaves it in out/<version>
#   uploaded  the last line of "Versions that were uploaded" in docs/BENCH.md
#   newest    the last test build before this one, or the last change on main
# The old ones get the pretend shop, because reminders are a part of Pro.
set -euo pipefail
cd "$(dirname "$0")/.."

pick() {
  local commit
  if [ "$1" = uploaded ]; then
    sed -n '/^## Versions that were uploaded/,/^## /p' docs/BENCH.md \
      | awk -F'|' '$4 ~ /`[0-9a-f]+`/ { gsub(/[` ]/, "", $4); gsub(/ /, "", $5); last = $4 " " $5 } END { print last }'
    return
  fi
  case "$1" in
    n306) echo "97502b0 3.50.3"; return ;;
    n355) echo "a14277f 3.50.3"; return ;;
    n363) echo "9be3db8 3.50.3"; return ;;
  esac
  commit="$(git rev-parse -q --verify 'refs/tags/nightly^{commit}' || true)"
  # The nightly run may have moved its page to this very change already.
  if [ -z "$commit" ] || [ "$commit" = "$(git rev-parse HEAD)" ] || ! git merge-base --is-ancestor "$commit" HEAD; then
    commit="$(git rev-parse HEAD^)"
  fi
  echo "$commit"
}

if [ "$1" = which ]; then
  pick "$2"
  exit
fi
version="$1"
out="$PWD/out/$version"
mkdir -p "$out"
source="$PWD"
options=(--build-number=2)
if [ "$version" != today ]; then
  read -r commit _ <<<"$(pick "$version")"
  [ -n "$commit" ] || { echo "::error::There is no commit for \"$version\"."; exit 1; }
  source="$PWD/out/source-$version"
  git worktree add --force --detach "$source" "$commit"
  options=(--build-number=1 --dart-define=STORE=fake)
fi
git -C "$source" log -1 --format='%h of %ci: %s' | tee "$out/about.txt"
cp "$source/apps/app/lib/l10n/app_en.arb" "$source/apps/app/lib/l10n/app_hi.arb" "$out/"
cd "$source/apps/app"
# Maven Central sometimes answers "too many requests" for a minute.
for wait in 60 120 stop; do
  if flutter build apk --release --target-platform android-x64 "${options[@]}"; then break; fi
  [ "$wait" != stop ] || exit 1
  sleep "$wait"
done
cp build/app/outputs/flutter-apk/app-release.apk "$out/app.apk"
