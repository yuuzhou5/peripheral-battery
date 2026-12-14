#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
APP="$PWD/build/Peripheral Battery.app"
mkdir -p "$APP/Contents/MacOS"
xcrun swiftc -swift-version 5 Sources/HID.swift Sources/Battery.swift Sources/main.swift -o "$APP/Contents/MacOS/PeripheralBattery" -framework AppKit -framework IOKit
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "$APP"
