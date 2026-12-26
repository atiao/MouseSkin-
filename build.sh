#!/bin/bash
# 一键构建 MeowCursor.app（macOS 13+，Apple Silicon / Intel 通用编译）
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="MeowCursor"
APP="build/${APP_NAME}.app"
mkdir -p build preview

echo "==> 编译 Swift 源码"
swiftc -O -swift-version 5 -target arm64-apple-macos13.0 Sources/*.swift -o "build/${APP_NAME}"

echo "==> 渲染预览图与图标"
"./build/${APP_NAME}" --snapshot "$PWD/preview" >/dev/null

echo "==> 导出示例素材包（矢量猫烘焙成 PNG 帧 + manifest.json）"
"./build/${APP_NAME}" --export-cat-pack "$PWD/packs/cat-example" >/dev/null
"./build/${APP_NAME}" --pack-check "$PWD/packs/cat-example"
"./build/${APP_NAME}" --preview-pack "$PWD/packs/cat-example" "$PWD/preview/pack_preview.png" >/dev/null

echo "==> 生成 AppIcon.icns"
ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET" && mkdir -p "$ICONSET"
SRC="preview/icon_1024.png"
for pair in "16 16x16" "32 16x16@2x" "32 32x32" "64 32x32@2x" "128 128x128" "256 128x128@2x" "256 256x256" "512 256x256@2x" "512 512x512" "1024 512x512@2x"; do
  size="${pair%% *}"; name="${pair##* }"
  sips -z "$size" "$size" "$SRC" --out "${ICONSET}/icon_${name}.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "build/AppIcon.icns"

echo "==> 组装 ${APP_NAME}.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "build/${APP_NAME}" "$APP/Contents/MacOS/${APP_NAME}"
cp "build/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>喵喵指针</string>
  <key>CFBundleDisplayName</key><string>喵喵指针</string>
  <key>CFBundleIdentifier</key><string>space.meowcursor.app</string>
  <key>CFBundleExecutable</key><string>MeowCursor</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
</dict>
</plist>
PLIST

echo "==> Ad-hoc 签名"
codesign --force --deep -s - "$APP" >/dev/null 2>&1 || true

echo "==> 完成：$APP"
echo "    启动：open \"$APP\"    退出：点菜单栏 🐱 → 退出喵喵指针"
