#!/bin/bash
# Setup script for the Claude cloud environment. It installs Flutter once and
# the result is cached. Keep it under about five minutes or it is not cached.
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.3}"
base="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux"

if [ ! -x /opt/flutter/bin/flutter ]; then
  curl -fsSL "$base/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" | tar -xJ -C /opt \
    || echo "Flutter could not be installed here. Claude will report this in its first task."
fi
git config --global --add safe.directory /opt/flutter
ln -sf /opt/flutter/bin/flutter /usr/local/bin/flutter
ln -sf /opt/flutter/bin/dart /usr/local/bin/dart
flutter --disable-analytics >/dev/null 2>&1 || true
flutter --version || true
exit 0
