#!/usr/bin/env bash
# Build an unsigned OpenAlign .ipa for SideStore.
# Requires Xcode 16 or newer on macOS. This script does not sign the app.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild was not found."
  echo "This Mac does not have Xcode, or this script is running on Linux."
  echo "On a Mac: install Xcode 16+, then run scripts/build-unsigned-ipa.sh"
  echo "Or push the repo and download the IPA from the GitHub Actions artifact."
  exit 1
fi

DERIVED="${DERIVED:-$ROOT/build/DerivedData}"
mkdir -p "$ROOT/build"

echo "Building OpenAlign (unsigned, iphoneos)…"
xcodebuild \
  -project "$ROOT/OpenAlign.xcodeproj" \
  -scheme OpenAlign \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP="$(find "$DERIVED/Build/Products/Release-iphoneos" -type d -name "OpenAlign.app" | head -n 1)"
if [[ -z "$APP" || ! -d "$APP" ]]; then
  echo "The .app bundle was not produced under $DERIVED/Build/Products/Release-iphoneos" >&2
  exit 1
fi

STAGE="$ROOT/build/Payload"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"

IPA="$ROOT/build/OpenAlign-unsigned.ipa"
rm -f "$IPA"
(
  cd "$ROOT/build"
  zip -r -y -q "OpenAlign-unsigned.ipa" Payload
)

if ! unzip -l "$IPA" | grep -q "Payload/OpenAlign.app/Info.plist"; then
  echo "The IPA layout is wrong:" >&2
  unzip -l "$IPA" | head
  exit 1
fi

APPEX="Payload/OpenAlign.app/PlugIns/OpenAlignWidgets.appex"
if ! unzip -l "$IPA" | grep -q "${APPEX}/Info.plist"; then
  echo "The widget extension is missing from the IPA:" >&2
  unzip -l "$IPA" | grep -i -E 'appex|PlugIns' || true
  exit 1
fi
rm -rf "$ROOT/build/appex-check"
unzip -o -q "$IPA" "$APPEX/Info.plist" "Payload/OpenAlign.app/Info.plist" -d "$ROOT/build/appex-check"
APP_VER=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$ROOT/build/appex-check/Payload/OpenAlign.app/Info.plist")
APP_BUILD=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$ROOT/build/appex-check/Payload/OpenAlign.app/Info.plist")
EXT_VER=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$ROOT/build/appex-check/${APPEX}/Info.plist")
EXT_BUILD=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$ROOT/build/appex-check/${APPEX}/Info.plist")
if [[ "$APP_VER" != "$EXT_VER" || "$APP_BUILD" != "$EXT_BUILD" ]]; then
  echo "Widget version ${EXT_VER} (${EXT_BUILD}) does not match app ${APP_VER} (${APP_BUILD})" >&2
  exit 1
fi
echo "Widget extension ${EXT_VER} (${EXT_BUILD}) is in the IPA."
echo "Wrote $IPA"
echo "Install it with SideStore (see README). It is unsigned on purpose."
