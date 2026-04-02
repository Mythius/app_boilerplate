#!/bin/zsh
set -e

DEVICE_ID="816D94D7-A6DD-42BB-99AD-64156DC82A73"  # iPhone 17

# Boot the simulator if it isn't already running
STATUS=$(xcrun simctl list devices | grep "$DEVICE_ID" | grep -o "(Booted)\|(Shutdown)" | tr -d '()')
if [[ "$STATUS" != "Booted" ]]; then
  echo "Booting iPhone simulator..."
  xcrun simctl boot "$DEVICE_ID"
  open -a Simulator
  # Wait for it to finish booting
  until xcrun simctl list devices | grep "$DEVICE_ID" | grep -q "Booted"; do
    sleep 1
  done
  echo "Simulator ready."
else
  echo "Simulator already running."
fi

flutter run -d "$DEVICE_ID"
