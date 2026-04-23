# SPR QuickLook

QuickLook preview and thumbnail generator for `.spr` files on macOS.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5](https://img.shields.io/badge/Swift-5-orange)
![License MIT](https://img.shields.io/badge/License-MIT-green)

## Features

- **QuickLook**: Preview `.spr` files in Finder (Space bar)
- **Thumbnails**: Automatic thumbnail generation in Finder
- **SPR Parser**: Supports indexed frames with 256-color palette and direct RGBA frames, with RLE compression

## Requirements

- macOS 13.0+
- Xcode 15.0+
- Apple Developer account (for signing)

## Installation

Download the latest release from the [Releases](https://github.com/rfperuch/SPRQuickLook/releases) page, unzip, and move `SPRQuickLook.app` to `/Applications`.

Then open it once so macOS registers the extensions. After that, `.spr` files will show previews and thumbnails automatically in Finder.

> **Gatekeeper:** The app is signed and notarized. If macOS still blocks it on first launch, right-click → Open.

## Build from source

### 1. Clone and open

```bash
git clone https://github.com/rfperuch/SPRQuickLook.git
cd SPRQuickLook
```

### 2. Configure signing

The project uses **Automatic signing**. Before building, update the Team ID to your own:

- Open `SPRQuickLook.xcodeproj` in Xcode
- Select each target → **Signing & Capabilities** → change the Team to your Apple Developer account

Or pass it directly on the command line:

```bash
TEAM="YOUR_TEAM_ID" xcodebuild -project SPRQuickLook.xcodeproj \
  -scheme SPRQuickLook -configuration Release \
  DEVELOPMENT_TEAM="$TEAM" build
```

### 3. Development build

```bash
./build.sh
```

Compiles in Release, copies the app to `build/`, and verifies signatures.

### 4. Distribution build (notarized)

Requires a **Developer ID Application** certificate and an app-specific password.

**Generating an app-specific password:**

1. Go to [appleid.apple.com](https://appleid.apple.com) and sign in
2. Under **Sign-In and Security**, click **App-Specific Passwords**
3. Click **Generate an app-specific password**
4. Enter a label (e.g. `notarytool`) and click **Create**
5. Copy the password shown — it will only be displayed once

```bash
./build.sh --release
```

You will be prompted for your Apple ID, Team ID, and app-specific password. The password input is hidden.

This will:
1. Compile a universal binary (arm64 + x86_64)
2. Verify signatures on the app and both extensions
3. Submit to Apple's notarization service and wait
4. Staple the notarization ticket
5. Package as `build/SPRQuickLook-<version>.zip`

### 5. Install locally

```bash
./install.sh
```

Copies the app to `/Applications`, registers it with Launch Services, and resets QuickLook.

## Project structure

```
SPRQuickLook/
├── SPRParser/                    # Framework: parses the .spr binary format
│   └── SPRParser.swift
├── SPRQuickLook/                 # Container app (registers file type and extensions)
│   ├── App.swift
│   └── Assets.xcassets/
├── QuickLookExtension/           # QuickLook preview (Space bar in Finder)
│   └── PreviewViewController.swift
├── ThumbnailExtension/           # Thumbnail generation in Finder
│   └── ThumbnailProvider.swift
├── build.sh                      # Build, sign, notarize, and package
└── install.sh                    # Install to /Applications
```

## SPR format

The parser supports SPR version 2.1+ with:

- **Header:** `SP` + version (minor, major bytes)
- **Indexed frames:** 256-color RGBA palette (1024 bytes at end of file)
  - Version ≥ 2.1: `width` + `height` + `rleSize` + RLE-compressed pixel indices
  - Version < 2.1: `width` + `height` + raw pixel indices
- **RGBA frames:** `width` + `height` + raw BGRA pixels (converted to RGBA)
- **RLE encoding:** `0x00 N` = N transparent pixels; `0x00 0x00` = 1 transparent pixel (escape)
- **Palette:** index 0 is always treated as fully transparent

Only the first valid frame is rendered for both preview and thumbnail.

## License

MIT
