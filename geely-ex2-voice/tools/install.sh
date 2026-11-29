#!/usr/bin/env bash
# Checks the car's platform key, then installs + opens the app.
#   bash tools/install.sh            (USB adb)
#   bash tools/install.sh 192.168.x.x   (adb over Wi-Fi, port 5555)
set -euo pipefail
cd "$(dirname "$0")/.."
export ANDROID_HOME="$(brew --prefix)/share/android-commandlinetools"
APKSIGNER="$ANDROID_HOME/build-tools/34.0.0/apksigner"
APK=app/build/outputs/apk/debug/app-debug.apk

[ $# -ge 1 ] && adb connect "$1:5555"
echo "Devices:"; adb devices
adb get-state >/dev/null 2>&1 || { echo "❌ No device. Check the adb connection to the screen."; exit 1; }

echo "Checking the car's platform key…"
TMP=$(mktemp -d)
adb pull /system/framework/framework-res.apk "$TMP/fw.apk" >/dev/null
CAR=$("$APKSIGNER" verify --print-certs "$TMP/fw.apk" | grep -m1 "certificate SHA-256 digest" | awk '{print $NF}')
OURS=$(openssl x509 -in keys/platform.x509.pem -outform DER | shasum -a 256 | awk '{print $1}')
echo "  car : $CAR"
echo "  ours: $OURS"
if [ "$CAR" != "$OURS" ]; then
  echo "❌ Keys do NOT match. The screen isn't signed with the AOSP test key — send this output to Claude."
  exit 1
fi
echo "✅ Keys match."

adb install -r "$APK"
adb shell am start -n com.zad.ex2voice/.ui.MainActivity
echo "✅ App opened on the screen. Press 'Diagnostics' and take a photo/screenshot."
echo "   Screenshot to your Mac:  adb exec-out screencap -p > diag.png"
