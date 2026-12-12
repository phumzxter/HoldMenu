#!/bin/bash
# Builds HoldMenu.app into dist/ and zips it (dist/HoldMenu.zip) for download.
# Used by install.sh, and to make the file attached to GitHub releases.
set -euo pipefail

APP_NAME="HoldMenu"
BUNDLE_ID="com.phumzxter.HoldMenu"
cd "$(dirname "$0")"

swift build -c release --product "$APP_NAME"
BIN="$(swift build -c release --show-bin-path)/$APP_NAME"

APP="dist/$APP_NAME.app"
rm -rf dist
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/$APP_NAME"
# Drop debug symbols: about half the size, and nothing the app needs to run.
strip -x "$APP/Contents/MacOS/$APP_NAME"
# The app icon, drawn by the app itself so it always matches the logo in the app.
mkdir -p "$APP/Contents/Resources"
ICONSET="$(mktemp -d)/AppIcon.iconset"
"$BIN" --make-iconset "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
VERSION="${VERSION:-$(git describe --tags --always 2>/dev/null || echo 1.0)}"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$APP_NAME</string>
    <key>CFBundleDisplayName</key><string>$APP_NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleExecutable</key><string>$APP_NAME</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleShortVersionString</key><string>${VERSION#v}</string>
    <key>CFBundleVersion</key><string>${VERSION#v}</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSAppleEventsUsageDescription</key><string>HoldMenu asks Finder which photo you selected, so it can check it for AI labels.</string>
</dict>
</plist>
EOF
# Signed on this Mac only (no Apple developer account), so macOS asks you to confirm it the first time.
codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
(cd dist && ditto -c -k --keepParent "$APP_NAME.app" "$APP_NAME.zip")
echo "Built $APP and dist/$APP_NAME.zip"
