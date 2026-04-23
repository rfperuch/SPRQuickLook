# SPR QuickLook

QuickLook and Thumbnail viewer for .SPR files on macOS.

## Features

- **QuickLook**: Preview .SPR files in Finder (Space bar)
- **Thumbnails**: Thumbnail generation for .SPR files in Finder
- **SPR Parser**: Supports indexed frames with palette and RGBA frames with RLE compression

## Requirements

- macOS 13.0+
- Xcode 15.0+
- Apple Developer Certificate (for extension signing)

## Build

```bash
# Build via command line
make build

# Or directly with xcodebuild
xcodebuild -project SPRQuickLook.xcodeproj -target SPRQuickLook -configuration Debug build
```

## Installation

```bash
# Install to /Applications
./install.sh

# Or manually
cp -R build/Debug/SPRQuickLook.app /Applications/
qlmanage -r
```

## Usage

After installation:

1. **QuickLook**: Select a .SPR file in Finder and press Space
2. **Thumbnails**: Thumbnails appear automatically in Finder

## Project Structure

```
SPRQuickLook/
├── SPRParser/                      # Framework for SPR file parsing
│   ├── SPRParser.swift             # Swift parser
│   ├── SPRParser.h                 # Framework header
│   ├── module.modulemap            # Module configuration
│   └── Info.plist
├── SPRQuickLook/                   # Main app
│   ├── App.swift                   # SwiftUI interface
│   ├── Info.plist                  # File type declaration (.spr)
│   ├── SPRQuickLook.entitlements   # Entitlements (sandbox)
│   └── Assets.xcassets/            # App icons
├── QuickLookExtension/             # QuickLook extension
│   ├── PreviewViewController.swift
│   ├── QuickLookExtension.entitlements
│   └── Info.plist
├── ThumbnailExtension/             # Thumbnail extension
│   ├── ThumbnailProvider.swift
│   ├── ThumbnailExtension.entitlements
│   └── Info.plist
├── Makefile                        # Build automation
└── install.sh                      # Installation script
```

## SPR Format

The parser supports SPR version 2.1+ format with:
- Header: "SP" + version (minor, major)
- Indexed frames with 256-color RGBA palette
  - Version >= 2.1: width (2 bytes) + height (2 bytes) + size (2 bytes) + RLE data
  - Version < 2.1: width (2 bytes) + height (2 bytes) + raw data
- Direct RGBA frames
- RLE compression: 0x00 followed by count indicates zero repetition
- Palette: 1024 bytes at end of file (256 colors × 4 bytes RGBA)

## Technical Notes

- QuickLook and Thumbnail extensions must be in **sandbox** (required on macOS)
- Signing must use a valid Apple Developer certificate
- The parser always renders **frame 0** (first frame)
- Pixel format: BGRA for Core Graphics compatibility (little-endian)

## Testing

The parser was tested with `test.spr` file.

## License

MIT
