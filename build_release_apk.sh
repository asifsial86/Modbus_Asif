#!/usr/bin/env bash
set -euo pipefail
if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK not found. Install Flutter and add it to PATH." >&2
  exit 1
fi
if [ ! -d android ]; then
  flutter create --platforms=android --org com.asifsial.modbus .
fi
flutter pub get
flutter analyze
flutter build apk --release
echo "APK: build/app/outputs/flutter-apk/app-release.apk"
