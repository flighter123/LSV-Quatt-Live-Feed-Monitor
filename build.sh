#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin ]] || { echo "Gebruik macOS met Xcode Command Line Tools." >&2; exit 1; }
mkdir -p build
work=$(mktemp -d build/local.XXXXXXXX)
app="$work/Quatt Hybride Live Feed Monitor.app"
icons="$work/AppIcon.iconset"
mkdir -p "$app/Contents/"{MacOS,Resources} "$icons"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Quatt-live-monitor.html "$app/Contents/Resources/"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [[ $scale == 2 ]]; then suffix="@2x"; fi
    pixels=$((size * scale))
    sips -z "$pixels" "$pixels" Resources/AppIcon.png --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
  done
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/AppIcon.icns"
xcrun --sdk macosx swiftc -swift-version 5 -O -target "$(uname -m)-apple-macosx11.0" Sources/*.swift -framework AppKit -framework WebKit -lsqlite3 -o "$app/Contents/MacOS/QuattFeed"
codesign --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
