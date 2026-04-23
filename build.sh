#!/bin/bash
set -e

echo "=== Building SPRQuickLook ==="

xcodebuild -project SPRQuickLook.xcodeproj \
           -scheme SPRQuickLook \
           -configuration Release \
           build \
           | grep -E "(error:|warning:|^\*\* BUILD)"

mkdir -p build
cp -R ~/Library/Developer/Xcode/DerivedData/SPRQuickLook-*/Build/Products/Release/SPRQuickLook.app build/

echo ""
echo "=== Verifying signatures ==="
codesign --verify --verbose=1 build/SPRQuickLook.app
codesign --verify --verbose=1 build/SPRQuickLook.app/Contents/PlugIns/QuickLookExtension.appex
codesign --verify --verbose=1 build/SPRQuickLook.app/Contents/PlugIns/ThumbnailExtension.appex

echo ""
echo "=== Build complete: build/SPRQuickLook.app ==="
