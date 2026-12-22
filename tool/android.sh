#!/usr/bin/env bash
# Genera la cartella android/ con la versione di Flutter installata.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter create --platforms=android --org io.github.dadokkio --project-name sottoghiaccio .
sed -i.bak 's/android:label="[^"]*"/android:label="Sottoghiaccio"/' android/app/src/main/AndroidManifest.xml
rm -f android/app/src/main/AndroidManifest.xml.bak
# Icona
for d in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  cp "tool/icon/ic_$d.png" "android/app/src/main/res/mipmap-$d/ic_launcher.png"
done
# Firebase vuole almeno Android 6, e la versione finale deve poter usare la rete.
for f in android/app/build.gradle.kts android/app/build.gradle; do
  [ -f "$f" ] && sed -i.bak -E 's/minSdk( = |Version )flutter\.minSdkVersion/minSdk\1 23/' "$f" && rm -f "$f.bak"
done
grep -q 'android.permission.INTERNET' android/app/src/main/AndroidManifest.xml || \
  sed -i.bak 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' android/app/src/main/AndroidManifest.xml
rm -f android/app/src/main/AndroidManifest.xml.bak
grep -n 'minSdk' android/app/build.gradle* || true
