#!/bin/bash
# Installs HoldMenu: builds it, puts HoldMenu.app in /Applications, starts it at login, and opens it.
# Run from the project folder:  ./install.sh
set -euo pipefail

APP_NAME="HoldMenu"
BUNDLE_ID="com.phumzxter.HoldMenu"
APP_DIR="/Applications/$APP_NAME.app"
AGENT="$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"
cd "$(dirname "$0")"

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

step "Checking for Swift"
if ! xcrun --find swift >/dev/null 2>&1; then
    echo "Swift isn't installed. A window will open to install Apple's Command Line Tools (free, about 1 GB)."
    echo "When it finishes, run ./install.sh again."
    xcode-select --install || true
    exit 1
fi
swift --version 2>&1 | head -1

step "Building (the first build takes about a minute)"
swift build -c release --product "$APP_NAME"
BIN="$(swift build -c release --show-bin-path)/$APP_NAME"

step "Installing $APP_DIR"
# Stop a running copy first.
launchctl bootout "gui/$(id -u)/$BUNDLE_ID" 2>/dev/null || true
pkill -x "$APP_NAME" 2>/dev/null || true
sleep 1

STAGE="$(mktemp -d)/$APP_NAME.app"
mkdir -p "$STAGE/Contents/MacOS"
cp "$BIN" "$STAGE/Contents/MacOS/$APP_NAME"
VERSION="$(git describe --tags --always 2>/dev/null || echo 1.0)"
cat > "$STAGE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$APP_NAME</string>
    <key>CFBundleDisplayName</key><string>$APP_NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleExecutable</key><string>$APP_NAME</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF
# Sign it on this Mac (no Apple developer account needed). macOS ties the Accessibility permission to this signature.
codesign --force --sign - --identifier "$BUNDLE_ID" "$STAGE"

if [ -w /Applications ]; then
    rm -rf "$APP_DIR"
    cp -R "$STAGE" "$APP_DIR"
else
    echo "Your password is needed to copy the app into /Applications."
    sudo rm -rf "$APP_DIR"
    sudo cp -R "$STAGE" "$APP_DIR"
fi
rm -rf "$(dirname "$STAGE")"

step "Starting at login"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$BUNDLE_ID</string>
    <key>ProgramArguments</key>
    <array><string>$APP_DIR/Contents/MacOS/$APP_NAME</string></array>
    <key>RunAtLoad</key><true/>
    <!-- Restart it if it crashes, but not after you choose Quit. -->
    <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
    <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
EOF
launchctl bootstrap "gui/$(id -u)" "$AGENT"

cat <<'EOF'

==> Done. HoldMenu is running: look for the ◎ icon in the menu bar.

One last step, the first time only:
  macOS will ask to give HoldMenu Accessibility access. Click "Open System Settings",
  then turn on HoldMenu under Privacy & Security → Accessibility.
  The hold menu switches on by itself a couple of seconds later. No restart needed.

Try it: in Safari, press and hold still for half a second, slide towards a button, and lift.
Change the menus: ◎ menu → Edit menus…
Update later:     git pull && ./install.sh
Remove:           ./uninstall.sh
EOF
