#!/bin/bash

# SPRQuickLook Installation Script
# Run with: ./install.sh

APP_NAME="SPRQuickLook.app"
BUILD_DIR="build"
INSTALL_DIR="/Applications"

echo "=== Installing SPRQuickLook ==="

# Check if build exists
if [ ! -d "$BUILD_DIR/$APP_NAME" ]; then
    echo "Error: Build not found. Run 'make build' first."
    exit 1
fi

# Stop app if running
echo "Stopping previous instances..."
killall "$APP_NAME" 2>/dev/null || true

# Copy to Applications
echo "Copying to $INSTALL_DIR..."
cp -R "$BUILD_DIR/$APP_NAME" "$INSTALL_DIR/"

# Register app
echo "Registering application..."
/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister -f -R -trusted "$INSTALL_DIR/$APP_NAME"

# Reset QuickLook
echo "Resetting QuickLook..."
qlmanage -r

echo ""
echo "=== Installation complete ==="
echo "The app has been installed to $INSTALL_DIR/$APP_NAME"
echo "To test:"
echo "1. Select a .spr file in Finder"
echo "2. Press Space for QuickLook preview"
echo "3. Thumbnails will appear automatically"
