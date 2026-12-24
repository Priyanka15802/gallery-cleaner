#!/usr/bin/env bash
# A pull request may change one track's folders, never both.
# Usage: track_guard.sh <base-ref>
# Prints track=a, track=b, track=owner or track=none. Exits 1 when it is wrong.
set -euo pipefail
base="${1:?base ref missing}"

a='^(packages/engine/|apps/engine_lab/|testdata/|tool/|\.github/|docs/(TRACK_A|DECISIONS_A|BENCH)\.md$)'
b='^(apps/app/|packages/ui_kit/|store/|brand/|docs/(TRACK_B|DECISIONS_B)\.md$)'
either='^(docs/(CONTRACT_REQUESTS|TRACK_C)\.md$|docs/input/|README\.md$|\.gitignore$)'
owner='^(packages/contracts/|CLAUDE\.md$|docs/PRODUCT\.md$|docs/PROJECT_INSTRUCTIONS_[AB]\.md$)'

in_a='' in_b='' in_owner='' unknown=''
while IFS= read -r file; do
  [ -n "$file" ] || continue
  if [[ "$file" =~ $a ]]; then in_a+="  $file"$'\n'
  elif [[ "$file" =~ $b ]]; then in_b+="  $file"$'\n'
  elif [[ "$file" =~ $owner ]]; then in_owner+="  $file"$'\n'
  elif [[ "$file" =~ $either ]]; then :
  else unknown+="  $file"$'\n'
  fi
done < <(git diff --name-only "$base"...HEAD)

if [ -n "$unknown" ]; then
  printf '::error::These files belong to no track. Move them into your own folders:\n%s' "$unknown"
  exit 1
fi
if [ -n "$in_a" ] && [ -n "$in_b" ]; then
  printf '::error::This changes both tracks. Split it into two pull requests.\nTrack A:\n%sTrack B:\n%s' "$in_a" "$in_b"
  exit 1
fi
if [ -n "$in_owner" ]; then
  printf 'track=owner\nThe owner has to merge this one:\n%s' "$in_owner"
elif [ -n "$in_a" ]; then echo "track=a"
elif [ -n "$in_b" ]; then echo "track=b"
else echo "track=none"
fi
