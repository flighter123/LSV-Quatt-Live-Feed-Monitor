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
cp Resources/Quatt-live-monitor.html Resources/AppIcon.png "$app/Contents/Resources/"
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
compile() {
  local arch=$1
  echo "Compileer $arch"
  xcrun swiftc -sdk "$sdk" -swift-version 5 -O -target "$arch-apple-macosx$minimum" \
    Sources/*.swift -framework AppKit -framework WebKit -lsqlite3 -o "$work/$arch"
}

compile arm64
if ! compile x86_64 2>"$work/intel.log"; then
  if grep -Eiq 'libswiftCompatibility.*missing arch.*x86_64' "$work/intel.log"; then
    echo "De Swift-bibliotheken missen Intel-ondersteuning. Gebruik GitHub Actions voor de Universal-app (zie BUILD.md)." >&2
  else
    cat "$work/intel.log" >&2
  fi
  exit 1
fi
cat "$work/intel.log" >&2
exe="$app/Contents/MacOS/QuattFeed"
xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$exe"
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
xcrun lipo "$exe" -verify_arch arm64 x86_64
zip="Quatt-Monitor-$version-Universal.zip"
ditto -c -k --keepParent "$app" "$work/$zip"
(
  cd "$work"
  unzip -tq "$zip"
  ditto -x -k "$zip" verify
  restored="verify/Quatt Hybride Live Feed Monitor.app"
  codesign --verify --strict --all-architectures "$restored"
  cmp ../../Resources/AppIcon.png "$restored/Contents/Resources/AppIcon.png"
  xcrun lipo "$restored/Contents/MacOS/QuattFeed" -verify_arch arm64 x86_64
  shasum -a 256 "$zip" > SHA256SUMS
  shasum -a 256 -c SHA256SUMS
)
mkdir -p build/universal
mv "$work/$zip" "$work/SHA256SUMS" build/universal/
cat build/universal/SHA256SUMS
echo "Gereed in build/universal/"
