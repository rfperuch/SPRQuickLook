#!/bin/bash
# Usage:
#   ./build.sh                        # development build (Apple Development cert)
#   ./build.sh --release              # universal build + notarize + staple + zip
#
# For --release, set these env vars or pass as arguments:
#   APPLE_ID       your Apple ID email
#   APPLE_PASSWORD app-specific password (appleid.apple.com → App-Specific Passwords)
#   TEAM_ID        your 10-char Team ID (found in developer.apple.com/account)
#
# Example:
#   APPLE_ID="you@email.com" APPLE_PASSWORD="xxxx-xxxx-xxxx-xxxx" TEAM_ID="Q77ADBRADG" \
#     ./build.sh --release

set -e

RELEASE=0
for arg in "$@"; do
  [[ "$arg" == "--release" ]] && RELEASE=1
done

# ── Build ─────────────────────────────────────────────────────────────────────
if [[ $RELEASE -eq 1 ]]; then
  echo "=== Building SPRQuickLook (Release · Universal) ==="
  SIGN_ID="Developer ID Application"
  EXTRA_FLAGS="ONLY_ACTIVE_ARCH=NO"
else
  echo "=== Building SPRQuickLook (Development) ==="
  SIGN_ID="Apple Development"
  EXTRA_FLAGS=""
fi

xcodebuild -project SPRQuickLook.xcodeproj \
           -scheme SPRQuickLook \
           -configuration Release \
           CODE_SIGN_IDENTITY="$SIGN_ID" \
           $EXTRA_FLAGS \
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

# ── Notarize ──────────────────────────────────────────────────────────────────
: "${APPLE_ID:?APPLE_ID not set}"
: "${APPLE_PASSWORD:?APPLE_PASSWORD not set}"
: "${TEAM_ID:?TEAM_ID not set}"

echo ""
echo "=== Notarizing ==="
ditto -c -k --keepParent build/SPRQuickLook.app build/SPRQuickLook-notarize.zip

xcrun notarytool submit build/SPRQuickLook-notarize.zip \
  --apple-id     "$APPLE_ID" \
  --password     "$APPLE_PASSWORD" \
  --team-id      "$TEAM_ID" \
  --wait

rm build/SPRQuickLook-notarize.zip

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
