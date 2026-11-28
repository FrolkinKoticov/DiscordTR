#!/bin/sh
set -e
cd "$(dirname "$0")"
swift build -c release
APP="$HOME/Applications/DiscordTR.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/DiscordTR "$APP/Contents/MacOS/"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>DiscordTR</string>
  <key>CFBundleIdentifier</key><string>local.discordtr</string>
  <key>CFBundleName</key><string>DiscordTR</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force -s - "$APP"
echo "Installed: $APP"
