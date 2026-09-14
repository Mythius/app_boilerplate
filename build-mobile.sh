#!/bin/zsh
set -e

# Builds release artifacts for Android and/or iOS.
# Usage: ./build-mobile.sh [android|ios|all]   (default: all)
TARGET="${1:-all}"

APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
AAB_PATH="build/app/outputs/bundle/release/app-release.aab"

# apksigner isn't on PATH (only platform-tools + cmdline-tools/latest/bin are,
# see CLAUDE.md) — find it under the newest installed build-tools version.
find_apksigner() {
  local sdk="${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}"
  ls -d "$sdk"/build-tools/*/ 2>/dev/null | sort -V | tail -1 | sed 's|$|apksigner|'
}

build_android() {
  # APK: for direct download off hangout.msouthwick.com (see CLAUDE.md "Distribution").
  echo "Building Android release APK..."
  flutter build apk --release

  echo "Verifying APK integrity..."
  unzip -t "$APK_PATH" > /dev/null

  local apksigner
  apksigner="$(find_apksigner)"
  if [[ -x "$apksigner" ]]; then
    "$apksigner" verify --print-certs "$APK_PATH"
  else
    echo "Warning: apksigner not found under \$ANDROID_HOME/build-tools; skipping signature verification."
  fi

  echo "Done. APK at $APK_PATH"

  # AAB: what Google Play Console actually wants for upload.
  echo
  echo "Building Android release App Bundle..."
  flutter build appbundle --release

  echo "Done. AAB at $AAB_PATH"
}

build_ios() {
  # No paid Apple Developer account / signing set up yet, so a signed
  # device or TestFlight build isn't possible — this builds an unsigned
  # app for the simulator only. See CLAUDE.md "Distribution".
  echo "Building iOS app for Simulator (unsigned — no real-device signing configured)..."
  flutter build ios --release --simulator

  echo "Done. App at build/ios/iphonesimulator/Runner.app"
  echo "Run it with: ./start-iphone.sh (or 'flutter run' against a booted simulator)"
}

case "$TARGET" in
  android)
    build_android
    ;;
  ios)
    build_ios
    ;;
  all)
    build_android
    echo
    build_ios
    ;;
  *)
    echo "Usage: $0 [android|ios|all]"
    exit 1
    ;;
esac
