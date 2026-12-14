#!/usr/bin/env bash
# Builds DJVis and wraps the executable into build/DJVis.app so macOS grants
# the system-audio-capture permission (it requires a bundle with Info.plist).
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG="${CONFIG:-release}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"   # set to a dev cert to keep TCC permission across rebuilds

swift build -c "$CONFIG" --product DJVis
BIN="$(swift build -c "$CONFIG" --show-bin-path)/DJVis"

APP="build/DJVis.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DJVis"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -R Resources/*.lproj "$APP/Contents/Resources/"

codesign --force --sign "$SIGN_IDENTITY" --identifier de.l4553.djvis "$APP"
echo "Built $APP"
