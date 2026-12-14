#!/usr/bin/env bash
# Renders the app icon with scripts/make-icon.swift and packs it into Resources/AppIcon.icns.
set -euo pipefail
cd "$(dirname "$0")/.."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/icon" "$TMP/AppIcon.iconset"
cp scripts/make-icon.swift "$TMP/icon/main.swift"
swiftc -O "$TMP/icon/main.swift" -o "$TMP/make-icon"
"$TMP/make-icon" "$TMP/icon.png"

for s in 16 32 128 256 512; do
    sips -z $s $s "$TMP/icon.png" --out "$TMP/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
    sips -z $((s * 2)) $((s * 2)) "$TMP/icon.png" --out "$TMP/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/AppIcon.iconset" -o Resources/AppIcon.icns
cp "$TMP/icon.png" Resources/AppIcon.png
echo "Wrote Resources/AppIcon.icns"
