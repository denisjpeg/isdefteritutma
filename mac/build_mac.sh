#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_PATH="$ROOT_DIR/dist/İş Defteri.app"
CONTENTS="$APP_PATH/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RES_DIR="$CONTENTS/Resources"
WEB_DIR="$RES_DIR/web"

rm -rf "$APP_PATH"
mkdir -p "$MACOS_DIR" "$WEB_DIR"

echo "1) Web dosyaları kopyalanıyor..."
cp "$ROOT_DIR/web/index.html" "$WEB_DIR/"
cp "$ROOT_DIR/web/"*.js "$WEB_DIR/"
cp "$ROOT_DIR/web/"*.svg "$WEB_DIR/" 2>/dev/null || true
cp "$ROOT_DIR/web/"*.png "$WEB_DIR/" 2>/dev/null || true

echo "2) macOS uygulaması derleniyor..."
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

ARM_OK=0
X86_OK=0

if swiftc -O -target arm64-apple-macosx12.0 "$SCRIPT_DIR/main.swift" -framework Cocoa -framework WebKit -framework UniformTypeIdentifiers -o "$TMP_DIR/IsDefteri_arm64" 2>/dev/null; then
  ARM_OK=1
fi

if swiftc -O -target x86_64-apple-macosx12.0 "$SCRIPT_DIR/main.swift" -framework Cocoa -framework WebKit -framework UniformTypeIdentifiers -o "$TMP_DIR/IsDefteri_x86_64" 2>/dev/null; then
  X86_OK=1
fi

if [ "$ARM_OK" -eq 1 ] && [ "$X86_OK" -eq 1 ]; then
  lipo -create "$TMP_DIR/IsDefteri_arm64" "$TMP_DIR/IsDefteri_x86_64" -output "$MACOS_DIR/IsDefteri"
elif [ "$ARM_OK" -eq 1 ]; then
  cp "$TMP_DIR/IsDefteri_arm64" "$MACOS_DIR/IsDefteri"
else
  swiftc -O "$SCRIPT_DIR/main.swift" -framework Cocoa -framework WebKit -framework UniformTypeIdentifiers -o "$MACOS_DIR/IsDefteri"
fi

chmod +x "$MACOS_DIR/IsDefteri"

echo "3) Info.plist oluşturuluyor..."
cat > "$CONTENTS/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>tr</string>
  <key>CFBundleDisplayName</key>
  <string>İş Defteri</string>
  <key>CFBundleExecutable</key>
  <string>IsDefteri</string>
  <key>CFBundleIdentifier</key>
  <string>com.example.isdefteri</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>İş Defteri</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>12.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

xattr -cr "$APP_PATH" 2>/dev/null || true
codesign --force --deep --sign - "$APP_PATH" 2>/dev/null || true

echo "Tamamlandı: $APP_PATH"
