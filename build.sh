#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin ]] || { echo "Gebruik macOS met Xcode Command Line Tools." >&2; exit 1; }
mkdir -p build
work=$(mktemp -d build/.local.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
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

version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
sdk=$(xcrun --sdk macosx --show-sdk-path)
for arch in arm64 x86_64; do
  echo "Compileer $arch"
  xcrun swiftc -sdk "$sdk" -swift-version 5 -O -target "$arch-apple-macosx$minimum" \
    Sources/*.swift -framework AppKit -framework WebKit -lsqlite3 -o "$work/$arch"
done
xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$work/universal"

package_app() {
  local name=$1 binary=$2 expected=$3
  local exe="$app/Contents/MacOS/QuattFeed"
  local zip="$work/Quatt-Monitor-$version-$name.zip"
  cp "$work/$binary" "$exe"
  codesign --force --sign - "$app"
  codesign --verify --strict --all-architectures "$app"
  local actual
  actual=$(xcrun lipo -archs "$exe")
  if [[ "$actual" != "$expected" && ! ( "$binary" == universal && "$actual" == "x86_64 arm64" ) ]]; then
    echo "Onverwachte architectuur voor $name ($actual)" >&2
    exit 1
  fi
  ditto -c -k --keepParent "$app" "$zip"
  unzip -tq "$zip"
}

package_app Apple-Silicon arm64 arm64
package_app Intel x86_64 x86_64
package_app Universal universal "arm64 x86_64"
(
  cd "$work"
  shasum -a 256 ./*.zip > SHA256SUMS
  shasum -a 256 -c SHA256SUMS
)
mv "$work"/*.zip "$work/SHA256SUMS" build/
echo "Drie ZIP-bestanden en SHA256SUMS staan in build/"
