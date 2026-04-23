.PHONY: all build clean install

all: build

build:
	xcodebuild -project SPRQuickLook.xcodeproj -scheme SPRQuickLook -configuration Release build
	mkdir -p build
	cp -R ~/Library/Developer/Xcode/DerivedData/SPRQuickLook-*/Build/Products/Release/SPRQuickLook.app build/

clean:
	xcodebuild -project SPRQuickLook.xcodeproj -scheme SPRQuickLook clean
	rm -rf build

install: build
	./install.sh
