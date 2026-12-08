#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== CarBox preflight =="
plutil -lint CarBox.xcodeproj/project.pbxproj
plutil -lint CarPlay-Integration/SceneManifest.example.plist
if ! command -v xcodebuild >/dev/null; then
  echo "Xcode not installed; project build not tested."
  exit 2
fi
xcodebuild -version
xcodebuild -list -project CarBox.xcodeproj
xcodebuild -project CarBox.xcodeproj -scheme CarBox -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
echo "iPhone simulator build successful. CarPlay video still requires entitlement and vehicle support."
