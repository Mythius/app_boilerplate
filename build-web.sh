#!/bin/zsh
set -e

# Builds the Flutter web release bundle into build/web/.
# Override the backend URL with: API_BASE_URL=https://... ./build-web.sh
API_BASE_URL="${API_BASE_URL:-https://hangout.msouthwick.com}"

echo "Building web release (API_BASE_URL=$API_BASE_URL)..."
flutter build web --release --dart-define=API_BASE_URL="$API_BASE_URL"

echo "Done. Output in build/web/"
echo "Preview locally with: cd build/web && python3 -m http.server 8080"
