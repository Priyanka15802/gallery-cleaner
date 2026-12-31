#!/usr/bin/env bash
# Gets packages, analyzes and tests every Dart or Flutter project that exists.
# On GitHub the parts run side by side, because together they took 25 minutes:
#   bash tool/each_package.sh engine | app | rest
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

part="${1:-all}"
case "$part" in
  all | engine | app | rest) ;;
  *) echo "::error::Say engine, app or rest, or nothing for all of them."; exit 2 ;;
esac

wanted() {
  case "$1" in
    packages/engine) [ "$part" = all ] || [ "$part" = engine ] ;;
    apps/app) [ "$part" = all ] || [ "$part" = app ] ;;
    *) [ "$part" = all ] || [ "$part" = rest ] ;;
  esac
}

check() {
  cd "$1" || return 1
  if grep -qE '^[[:space:]]*sdk:[[:space:]]*flutter[[:space:]]*$' pubspec.yaml; then
    flutter pub get || return 1
    flutter analyze || return 1
    if [ -d test ]; then flutter test || return 1; fi
  else
    dart pub get || return 1
    dart analyze --fatal-infos || return 1
    if [ -d test ]; then dart test || return 1; fi
  fi
}

failed=0
found=0
while IFS= read -r spec; do
  dir="$(dirname "$spec")"
  wanted "$dir" || continue
  found=1
  echo "::group::$dir"
  if ( check "$dir" ); then
    echo "ok: $dir"
  else
    echo "::error::Checks failed in $dir"
    failed=1
  fi
  echo "::endgroup::"
done < <(find packages apps -maxdepth 2 -name pubspec.yaml 2>/dev/null | sort)

if [ "$found" -eq 0 ]; then
  echo "::error::No projects found. Something is wrong with the checkout."
  exit 1
fi
exit "$failed"
