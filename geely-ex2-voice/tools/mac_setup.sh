#!/usr/bin/env bash
# One-time setup + build on macOS. Run from the geely-ex2-voice folder:
#   bash tools/mac_setup.sh
set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf "\n\033[1;34m==> %s\033[0m\n" "$*"; }

step "1/5 Homebrew"
if ! command -v brew >/dev/null; then
  echo "Homebrew not installed. Install it first (paste in Terminal), then run this script again:"
  echo '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
  exit 1
fi

step "2/5 Java 17 + Android command-line tools + adb"
brew list --cask temurin@17 >/dev/null 2>&1 || brew install --cask temurin@17
brew list --cask android-commandlinetools >/dev/null 2>&1 || brew install --cask android-commandlinetools
brew list --cask android-platform-tools >/dev/null 2>&1 || brew install --cask android-platform-tools

export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
export ANDROID_HOME="$(brew --prefix)/share/android-commandlinetools"

step "3/5 Android SDK packages (platform 28, build-tools 34)"
yes | sdkmanager --sdk_root="$ANDROID_HOME" --licenses >/dev/null || true
sdkmanager --sdk_root="$ANDROID_HOME" "platforms;android-28" "build-tools;34.0.0" "platform-tools"
echo "sdk.dir=$ANDROID_HOME" > local.properties

step "4/5 AOSP platform test key"
mkdir -p keys
fetch() { # $1 = file name
  for ref in main android9-release; do
    url="https://android.googlesource.com/platform/build/+/refs/heads/$ref/target/product/security/$1?format=TEXT"
    if curl -fsSL "$url" | base64 --decode > "keys/$1" 2>/dev/null && [ -s "keys/$1" ]; then
      echo "  got $1 ($ref)"; return 0
    fi
  done
  echo "  could not download $1 — put it in keys/ manually"; return 1
}
[ -s keys/platform.pk8 ] || fetch platform.pk8
[ -s keys/platform.x509.pem ] || fetch platform.x509.pem
bash tools/make_platform_keystore.sh

step "5/5 Build APK"
chmod +x gradlew
./gradlew assembleDebug
echo
echo "✅ APK: app/build/outputs/apk/debug/app-debug.apk"
echo "Next: connect the car with adb, then run:  bash tools/install.sh"
