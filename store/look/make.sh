#!/usr/bin/env bash
# Draws the camera and its cards for the store pictures again: first.png and wide.png.
# Needs Node and Playwright with its browser. Afterwards run store/make.sh.
set -euo pipefail
cd "$(dirname "$0")"
npm install --no-save --no-package-lock three@0
node cards.mjs
node scenes.mjs
rm card?.png
echo "Done. Look at first.png and wide.png, then run store/make.sh."
