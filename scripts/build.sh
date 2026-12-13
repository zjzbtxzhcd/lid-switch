#!/bin/bash
# Build a universal, ad-hoc signed macOS bundle from audited sources.
set -euo pipefail
cd "$(dirname "$0")/.."
export CLANG_MODULE_CACHE_PATH="$PWD/.build/modules"
mkdir -p .build/{Laptop.iconset,modules} dist
scratch="$(mktemp -d "$PWD/.build/stage.XXXXXXXX")"
image="$scratch/image"
app="$image/合盖开关.app"
bin="$app/Contents/MacOS/LidSwitch"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/Info.plist "$app/Contents/"
swiftc -swift-version 5 -parse-as-library scripts/Icon.swift -o .build/icon
.build/icon
iconutil -c icns .build/Laptop.iconset -o "$app/Contents/Resources/Laptop.icns"
for arch in arm64 x86_64; do
  swiftc -swift-version 5 -O -parse-as-library -target "$arch-apple-macos13.0" src/Power.swift src/Main.swift -o "$scratch/$arch"
done
lipo -create "$scratch/arm64" "$scratch/x86_64" -output "$bin"
lipo "$bin" -verify_arch arm64 x86_64
codesign --force --timestamp=none --options runtime --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"
ditto -c -k --norsrc --keepParent "$app" "$scratch/LidSwitch-macOS.zip"
cp "$scratch/LidSwitch-macOS.zip" dist/
if [[ "${1:-}" != "--zip-only" ]]; then
  ln -s /Applications "$image/Applications"
  hdiutil create -volname "合盖开关" -srcfolder "$image" -fs HFS+ -format UDZO "$scratch/LidSwitch-2.0.0.dmg"
  hdiutil verify "$scratch/LidSwitch-2.0.0.dmg"
  cp "$scratch/LidSwitch-2.0.0.dmg" dist/
  (cd dist && shasum -a 256 LidSwitch-2.0.0.dmg LidSwitch-macOS.zip > SHA256SUMS && cat SHA256SUMS)
fi
