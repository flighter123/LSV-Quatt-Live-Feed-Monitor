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
mode=${1:-auto}
case "$mode" in
  auto|all|arm64) ;;
  *) echo "Gebruik bash build.sh [auto|all|arm64]" >&2; exit 2 ;;
esac
compile() {
  local arch=$1
  echo "Compileer $arch"
  xcrun swiftc -sdk "$sdk" -swift-version 5 -O -target "$arch-apple-macosx$minimum" \
    Sources/*.swift -framework AppKit -framework WebKit -lsqlite3 -o "$work/$arch"
}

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

compile arm64
package_app Apple-Silicon arm64 arm64
out=build/apple-silicon
if [[ "$mode" != arm64 ]]; then
  if compile x86_64 2>"$work/intel.log"; then
    cat "$work/intel.log" >&2
    xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$work/universal"
    package_app Intel x86_64 x86_64
    package_app Universal universal "arm64 x86_64"
    out=build
  elif [[ "$mode" == auto ]] && grep -Eiq 'libswiftCompatibility.*missing arch.*x86_64' "$work/intel.log"; then
    cp "$work/intel.log" build/intel.log
    echo "De Swift-bibliotheken missen Intel-ondersteuning. Alleen Apple Silicon is gebouwd." >&2
    echo "Zie build/intel.log. Download alle drie de ZIP-bestanden via GitHub Actions (zie BUILD.md)." >&2
  else
    cat "$work/intel.log" >&2
    exit 1
  fi
fi
mkdir -p "$out"
(
  cd "$work"
  shasum -a 256 ./*.zip > SHA256SUMS
  shasum -a 256 -c SHA256SUMS
)
mv "$work"/*.zip "$work/SHA256SUMS" "$out/"
echo "Nieuwe bestanden in $out/"
cat "$out/SHA256SUMS"
