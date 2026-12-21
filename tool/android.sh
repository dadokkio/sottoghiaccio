#!/usr/bin/env bash
# Genera la cartella android/ con la versione di Flutter installata.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter create --platforms=android --org io.github.dadokkio --project-name sottoghiaccio .
sed -i.bak 's/android:label="[^"]*"/android:label="Sottoghiaccio"/' android/app/src/main/AndroidManifest.xml
rm -f android/app/src/main/AndroidManifest.xml.bak
