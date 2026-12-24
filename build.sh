#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
case "${1:---universal}" in
  --universal) mode=universal; package=Universal; architectures=(arm64 x86_64) ;;
  --arm64) mode=arm64; package=AppleSilicon; architectures=(arm64) ;;
  --help|-h) echo "Gebruik: bash build.sh [--arm64 | --universal]"; exit 0 ;;
  *) echo "Onbekende optie. Gebruik --arm64 of --universal." >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || { echo "Geef maximaal één bouwoptie mee." >&2; exit 2; }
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
exe="$app/Contents/MacOS/QuattFeed"
if [[ $mode == universal ]]; then
  if ! compile x86_64 2>"$work/intel.log"; then
    if grep -Eiq 'libswiftCompatibility.*missing arch.*x86_64' "$work/intel.log"; then
      echo "De Swift-bibliotheken missen Intel-ondersteuning. Gebruik lokaal bash build.sh --arm64 of GitHub Actions voor een Universal-app (zie BUILD.md)." >&2
    else
      cat "$work/intel.log" >&2
    fi
    exit 1
  fi
  cat "$work/intel.log" >&2
  xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$exe"
else
  cp "$work/arm64" "$exe"
fi
chmod +x "$exe"
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
xcrun lipo "$exe" -verify_arch "${architectures[@]}"
zip="Quatt-Monitor-$version-$package.zip"
ditto -c -k --keepParent "$app" "$work/$zip"
(
  cd "$work"
  unzip -tq "$zip"
  ditto -x -k "$zip" verify
  restored="verify/Quatt Hybride Live Feed Monitor.app"
  codesign --verify --strict --all-architectures "$restored"
  cmp ../../Resources/AppIcon.png "$restored/Contents/Resources/AppIcon.png"
  xcrun lipo "$restored/Contents/MacOS/QuattFeed" -verify_arch "${architectures[@]}"
  shasum -a 256 "$zip" > SHA256SUMS
  shasum -a 256 -c SHA256SUMS
)
mkdir -p "build/$mode"
mv "$work/$zip" "$work/SHA256SUMS" "build/$mode/"
cat "build/$mode/SHA256SUMS"
echo "Gereed in build/$mode/"

