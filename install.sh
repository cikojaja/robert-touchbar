#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$HOME/Applications/Robert Live.app"
CFG_DIR="$HOME/.robert-touchbar"
CFG="$CFG_DIR/config.json"

echo "🔨 Building Robert Live.app..."
mkdir -p "$HOME/Applications"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

clang -x objective-c -fobjc-arc -O2 \
  -framework Cocoa -framework IOKit \
  -F/System/Library/PrivateFrameworks -framework DFRFoundation \
  "$DIR/main.m" -o "$APP/Contents/MacOS/RobertLive"

cat > "$APP/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>RobertLive</string>
  <key>CFBundleIdentifier</key>
  <string>com.cikojaja.robert-touchbar</string>
  <key>CFBundleName</key>
  <string>Robert Live</string>
  <key>CFBundleDisplayName</key>
  <string>Robert Live</string>
  <key>CFBundleVersion</key>
  <string>1.0</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

# Create starter config if user doesn't have one yet (never overwrites existing config)
mkdir -p "$CFG_DIR"
if [ ! -f "$CFG" ]; then
  cp "$DIR/config.example.json" "$CFG"
  echo "📝 Created starter config at $CFG"
fi

pkill -x RobertLive 2>/dev/null || true
sleep 0.5
open "$APP"

echo "✅ Robert Live is running on your Touch Bar!"
echo "👉 Customize anytime: $CFG (or click the Robert icon in your top menu bar → Edit Config)"
