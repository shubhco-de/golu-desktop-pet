#!/bin/bash
# Build GoluPet.app on a Mac. Requirements: macOS 13+, Xcode Command Line Tools.
set -e
cd "$(dirname "$0")/.."
if [ ! -f Resources/sprites/golu-idle.png ]; then
  echo "Sprites missing, generating..."
  python3 scripts/make_sprites.py
fi
echo "Building (release)..."
swift build -c release
BIN=".build/release/GoluPet"
APP="dist/GoluPet.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/sprites"
cp "$BIN" "$APP/Contents/MacOS/GoluPet"
cp Resources/sprites/golu-*.png "$APP/Contents/Resources/sprites/"
VERSION="$(cat VERSION 2>/dev/null || echo 0.1.0)"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>GoluPet</string>
  <key>CFBundleDisplayName</key><string>Golu</string>
  <key>CFBundleIdentifier</key><string>com.shubh.golupet</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleExecutable</key><string>GoluPet</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
# Ad-hoc sign so it runs locally (not notarized; first launch: right-click > Open)
codesign --force --deep --sign - "$APP" || true
echo "Done: $APP"
echo "Run: open $APP   (menu-bar paw icon controls Golu; drag him, throw him, click him)"
