#!/bin/bash
#
# Builds Colimate and wraps the SwiftPM binary in a runnable .app bundle,
# with the same dev/release split as prtscn and insert.
#
# Usage:
#   ./build.sh            build the dev app (build/Colimate Dev.app)
#   ./build.sh run        build the dev app + (re)launch it
#   ./build.sh release    build the release app (build/Colimate.app)
#   ./build.sh install    build the release app + install into /Applications

set -euo pipefail
cd "$(dirname "$0")"

if [[ "${1:-}" == "install" || "${1:-}" == "release" ]]; then
  APP_NAME="Colimate"
  BUNDLE_ID="com.alejandrolacasa.colimate"
else
  APP_NAME="Colimate Dev"
  BUNDLE_ID="com.alejandrolacasa.colimate.dev"
fi

APP="build/${APP_NAME}.app"
VERSION="${COLIMATE_VERSION:-0.2.0}"
BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || echo 0)"
COMMIT="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"

swift build -c release --disable-sandbox

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp ".build/release/Colimate" "$APP/Contents/MacOS/${APP_NAME}"
cp "Resources/Info.plist" "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp "Resources/MenuBarIcon.svg" "$APP/Contents/Resources/"

# macOS 26 reads the layered icon actool compiles into Assets.car; the flat
# AppIcon.icns covers hosts without actool (it ships with Xcode, not the
# Command Line Tools). Both come from tools/IconGenerator.swift.
cp "Resources/AppIcon.icns" "$APP/Contents/Resources/"
ICON_BUILD=".build/icon"
compile_layered_icon() {
  rm -rf "$ICON_BUILD"
  mkdir -p "$ICON_BUILD"
  actool "Resources/AppIcon.icon" \
      --compile "$ICON_BUILD" \
      --platform macosx \
      --minimum-deployment-target 26.0 \
      --app-icon AppIcon \
      --output-partial-info-plist "$ICON_BUILD/icon.plist" >/dev/null 2>&1 \
    && [[ -f "$ICON_BUILD/Assets.car" ]]
}
if command -v actool >/dev/null 2>&1 && compile_layered_icon; then
  cp "$ICON_BUILD/Assets.car" "$APP/Contents/Resources/"
else
  /usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" "$APP/Contents/Info.plist"
  echo "note: no layered icon (actool missing or failed), bundled the flat AppIcon.icns."
fi

/usr/libexec/PlistBuddy \
  -c "Set :CFBundleIdentifier ${BUNDLE_ID}" \
  -c "Set :CFBundleName ${APP_NAME}" \
  -c "Set :CFBundleDisplayName ${APP_NAME}" \
  -c "Set :CFBundleExecutable ${APP_NAME}" \
  -c "Set :CFBundleShortVersionString ${VERSION}" \
  -c "Set :CFBundleVersion ${BUILD_NUMBER}" \
  -c "Add :ColimateCommit string ${COMMIT}" \
  "$APP/Contents/Info.plist"

# Releases are signed with the "Colimate Release" certificate that CI imports
# from repo secrets, so upgrades keep the same signer and Launch at Login
# survives them. Anywhere else the identity is missing and ad-hoc is enough.
SIGN_IDENTITY="Colimate Release"
if security find-identity -v -p codesigning | grep -qF "\"$SIGN_IDENTITY\""; then
  codesign --force --sign "$SIGN_IDENTITY" "$APP"
  echo "Signed with '$SIGN_IDENTITY'."
else
  codesign --force --sign - "$APP"
fi

echo "Built ${APP}"

quit_running_instance() {
  pkill -x "$APP_NAME" 2>/dev/null || true
  for _ in $(seq 1 30); do
    pgrep -x "$APP_NAME" >/dev/null 2>&1 || break
    sleep 0.1
  done
  pkill -9 -x "$APP_NAME" 2>/dev/null || true
}

if [[ "${1:-}" == "run" ]]; then
  quit_running_instance
  open "$APP"
fi

if [[ "${1:-}" == "install" ]]; then
  quit_running_instance
  rm -rf "/Applications/${APP_NAME}.app"
  ditto "$APP" "/Applications/${APP_NAME}.app"
  open "/Applications/${APP_NAME}.app"
  echo "Installed /Applications/${APP_NAME}.app"
fi
