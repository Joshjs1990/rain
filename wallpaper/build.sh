#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP="$PWD/build-wallpaper/RainWallpaper.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp wallpaper/Info.plist "$APP/Contents/Info.plist"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
xcrun --sdk macosx swiftc wallpaper/Daylight.swift wallpaper/RenderQuality.swift wallpaper/tests/main.swift -o "$PWD/build-wallpaper/test-daylight"
"$PWD/build-wallpaper/test-daylight"
xcrun --sdk macosx swiftc -swift-version 5 -O \
  -target arm64-apple-macos26.0 -sdk "$SDK" \
  rain/RainRenderer.swift rain/DropSimulation.swift rain/BokehField.swift rain/NeonClock.swift rain/SceneWorld.swift rain/RainStrings.swift rain/RiverWorld.swift rain/TokyoWorld.swift rain/TowersWorld.swift rain/LandingWorld.swift rain/AirportWorld.swift wallpaper/Daylight.swift wallpaper/LocalWeather.swift wallpaper/RenderQuality.swift wallpaper/main.swift \
  -framework AppKit -framework Metal -framework MetalKit -framework MetalPerformanceShaders \
  -framework QuartzCore -framework CoreText -framework ServiceManagement \
  -o "$APP/Contents/MacOS/RainWallpaper"
xcrun --sdk macosx metal -c rain/Shaders.metal -o "$PWD/build-wallpaper/Shaders.air"
xcrun --sdk macosx metallib "$PWD/build-wallpaper/Shaders.air" -o "$APP/Contents/Resources/default.metallib"
shopt -s nullglob
for image in rain/background*.{jpg,jpeg,heic,png}; do cp "$image" "$APP/Contents/Resources/"; done
plutil -lint "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
codesign --verify --strict --verbose=2 "$APP"
ditto -c -k --keepParent "$APP" "$PWD/build-wallpaper/RainWallpaper.zip"
