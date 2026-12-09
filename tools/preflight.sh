#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== CarBox preflight =="
plutil -lint CarBox.xcodeproj/project.pbxproj
plutil -lint CarBox/Info.plist
plutil -lint CarBox/CarBox.entitlements
plutil -lint CarBox/CarBox-PhoneOnly.entitlements
if ! command -v xcodebuild >/dev/null; then
  echo "Xcode not installed; project build not tested."
  exit 2
fi
xcodebuild -version
xcodebuild -list -project CarBox.xcodeproj
xcodebuild -project CarBox.xcodeproj -scheme CarBox -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
echo "iPhone Simulator derlemesi başarılı (imzasız). Araç ekranı için Apple'ın carplay-video + carplay-audio yetkileri ve imzalı cihaz derlemesi gerekir."
