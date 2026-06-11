#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIGURATION="${CONFIGURATION:-release}"
# "-" means ad-hoc signing, which needs no paid Apple Developer ID and is enough
# to run the app locally (TCC still prompts for audio capture at runtime).
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
APP_NAME="SoundSwitch"
APP_DIR="$ROOT_DIR/dist/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ENTITLEMENTS="$ROOT_DIR/Resources/SoundSwitch.entitlements"

cd "$ROOT_DIR"

swift build -c "$CONFIGURATION" --disable-index-store

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$ROOT_DIR/.build/$CONFIGURATION/$APP_NAME" "$MACOS_DIR/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

# Generate the placeholder icon on demand so the binary isn't committed.
if [ ! -f "$ROOT_DIR/Resources/AppIcon.icns" ]; then
    swift "$ROOT_DIR/Scripts/make-icon.swift"
fi
cp "$ROOT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"

chmod +x "$MACOS_DIR/$APP_NAME"

# Sign with the hardened runtime + entitlements so the experimental audio tap is
# permitted. Ad-hoc by default; override SIGN_IDENTITY for a distributable build.
codesign --force --sign "$SIGN_IDENTITY" \
    --entitlements "$ENTITLEMENTS" \
    --options runtime \
    "$APP_DIR"

codesign --verify --strict "$APP_DIR"

echo "Built and signed ($SIGN_IDENTITY) $APP_DIR"

# Distribution requires a paid Apple Developer ID (not configured here). With one:
#   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" Scripts/build-app.sh
#   ditto -c -k --keepParent "$APP_DIR" "dist/$APP_NAME.zip"
#   xcrun notarytool submit "dist/$APP_NAME.zip" --keychain-profile AC_PASSWORD --wait
#   xcrun stapler staple "$APP_DIR"
