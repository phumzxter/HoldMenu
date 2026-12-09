#!/bin/bash
# Removes HoldMenu: stops it, removes the login item and the app. Your menus.json is kept.
set -uo pipefail

BUNDLE_ID="com.phumzxter.HoldMenu"
APP_DIR="/Applications/HoldMenu.app"
AGENT="$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"

launchctl bootout "gui/$(id -u)/$BUNDLE_ID" 2>/dev/null
pkill -x HoldMenu 2>/dev/null
rm -f "$AGENT"
if [ -d "$APP_DIR" ]; then
    rm -rf "$APP_DIR" 2>/dev/null || sudo rm -rf "$APP_DIR"
fi
tccutil reset Accessibility "$BUNDLE_ID" >/dev/null 2>&1

echo "HoldMenu removed."
echo "Your menus are still in ~/Library/Application Support/HoldMenu/menus.json (delete that folder to remove them too)."
