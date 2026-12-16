#!/bin/bash
# Prepara el Mac per a les proves d'Android (només cal una vegada; instal·la programes: cal el sí d'en Sergi).
# Posa: Java 17, les eines de línia d'ordres d'Android i, amb elles, adb, la plataforma 35 i build-tools 35.0.0.
set -e
command -v brew > /dev/null || { echo "Cal Homebrew (https://brew.sh)."; exit 1; }
if ! /usr/libexec/java_home -v 17+ > /dev/null 2>&1; then brew install --cask temurin@17; fi
brew list --cask android-commandlinetools > /dev/null 2>&1 || brew install --cask android-commandlinetools
SDK=/opt/homebrew/share/android-commandlinetools
yes | sdkmanager --sdk_root="$SDK" --licenses > /dev/null
sdkmanager --sdk_root="$SDK" "platform-tools" "platforms;android-35" "build-tools;35.0.0"
echo "Fet. SDK a $SDK (adb a $SDK/platform-tools/adb)."
