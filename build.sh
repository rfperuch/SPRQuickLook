#!/bin/bash
# Usage:
#   ./build.sh           # development build (Apple Development cert)
#   ./build.sh --release # universal build + notarize + staple + zip (prompts for credentials)

set -e

RELEASE=0
for arg in "$@"; do
  [[ "$arg" == "--release" ]] && RELEASE=1
done

# ── Build ─────────────────────────────────────────────────────────────────────
if [[ $RELEASE -eq 1 ]]; then
  echo "=== Building SPRQuickLook (Release · Universal) ==="
  XCODE_FLAGS=(
    CODE_SIGN_STYLE=Manual
    CODE_SIGN_IDENTITY="Developer ID Application"
    PROVISIONING_PROFILE_SPECIFIER=""
    ONLY_ACTIVE_ARCH=NO
    "ARCHS=arm64 x86_64"
  )
else
  echo "=== Building SPRQuickLook (Development) ==="
  XCODE_FLAGS=(
    CODE_SIGN_IDENTITY="Apple Development"
  )
fi

xcodebuild -project SPRQuickLook.xcodeproj \
           -scheme SPRQuickLook \
           -configuration Release \
           "${XCODE_FLAGS[@]}" \
           build \
           | grep -E "(error:|warning:|^\*\* BUILD)"

mkdir -p build
cp -R ~/Library/Developer/Xcode/DerivedData/SPRQuickLook-*/Build/Products/Release/SPRQuickLook.app build/

# ── Verify signatures ─────────────────────────────────────────────────────────
echo ""
echo "=== Verifying signatures ==="
codesign --verify --verbose=1 build/SPRQuickLook.app
codesign --verify --verbose=1 build/SPRQuickLook.app/Contents/PlugIns/QuickLookExtension.appex
codesign --verify --verbose=1 build/SPRQuickLook.app/Contents/PlugIns/ThumbnailExtension.appex

if [[ $RELEASE -eq 0 ]]; then
  echo ""
  echo "=== Build complete: build/SPRQuickLook.app ==="
  exit 0
fi

# ── Architecture check ────────────────────────────────────────────────────────
echo ""
echo "=== Architecture ==="
lipo -info build/SPRQuickLook.app/Contents/MacOS/SPRQuickLook

# ── Re-sign for Developer ID (inside-out, with timestamp and hardened runtime) ─
# Xcode injects get-task-allow and skips --timestamp in local builds.
# Re-signing with our own entitlements files removes get-task-allow and adds
# the secure timestamp required for notarization.
echo ""
echo "=== Re-signing for Developer ID ==="

APP="build/SPRQuickLook.app"
SIGN_CERT="Developer ID Application"
CODESIGN_FLAGS=(--force --timestamp --options runtime --sign "$SIGN_CERT")

# 1. Frameworks (no entitlements)
for fw in \
  "$APP/Contents/PlugIns/QuickLookExtension.appex/Contents/Frameworks/SPRParser.framework" \
  "$APP/Contents/PlugIns/ThumbnailExtension.appex/Contents/Frameworks/SPRParser.framework"
do
  codesign "${CODESIGN_FLAGS[@]}" "$fw"
  echo "  signed: $(basename "$fw")"
done

# 2. Extensions (with their entitlements)
codesign "${CODESIGN_FLAGS[@]}" \
  --entitlements QuickLookExtension/QuickLookExtension.entitlements \
  "$APP/Contents/PlugIns/QuickLookExtension.appex"
echo "  signed: QuickLookExtension.appex"

codesign "${CODESIGN_FLAGS[@]}" \
  --entitlements ThumbnailExtension/ThumbnailExtension.entitlements \
  "$APP/Contents/PlugIns/ThumbnailExtension.appex"
echo "  signed: ThumbnailExtension.appex"

# 3. Main app
codesign "${CODESIGN_FLAGS[@]}" \
  --entitlements SPRQuickLook/SPRQuickLook.entitlements \
  "$APP"
echo "  signed: SPRQuickLook.app"

# ── Notarize ──────────────────────────────────────────────────────────────────
echo ""
echo "=== Notarization credentials ==="
read -r -p "Apple ID (email): " APPLE_ID
read -r -p "Team ID: " TEAM_ID
read -r -s -p "App-specific password: " APPLE_PASSWORD
echo ""

echo ""
echo "=== Notarizing ==="
ditto -c -k --keepParent build/SPRQuickLook.app build/SPRQuickLook-notarize.zip

NOTARY_OUTPUT=$(xcrun notarytool submit build/SPRQuickLook-notarize.zip \
  --apple-id  "$APPLE_ID" \
  --password  "$APPLE_PASSWORD" \
  --team-id   "$TEAM_ID" \
  --wait 2>&1)

echo "$NOTARY_OUTPUT"
rm -f build/SPRQuickLook-notarize.zip

SUBMISSION_ID=$(echo "$NOTARY_OUTPUT" | awk '/id:/ { print $2; exit }')

if ! echo "$NOTARY_OUTPUT" | grep -q "status: Accepted"; then
  echo ""
  echo "=== Notarization failed — fetching log ==="
  xcrun notarytool log "$SUBMISSION_ID" \
    --apple-id "$APPLE_ID" \
    --password "$APPLE_PASSWORD" \
    --team-id  "$TEAM_ID" 2>&1
  echo ""
  echo "Fix the issues above and run ./build.sh --release again."
  exit 1
fi

# ── Staple ────────────────────────────────────────────────────────────────────
echo ""
echo "=== Stapling ==="
xcrun stapler staple build/SPRQuickLook.app

# ── Package for distribution ──────────────────────────────────────────────────
echo ""
echo "=== Packaging ==="
VERSION=$(defaults read "$(pwd)/build/SPRQuickLook.app/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "1.0")
ZIP="build/SPRQuickLook-${VERSION}.zip"
ditto -c -k --keepParent build/SPRQuickLook.app "$ZIP"
echo "Distribution zip: $ZIP"

echo ""
echo "=== Release build complete ==="
