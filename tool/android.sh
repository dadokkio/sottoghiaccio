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
# Il controllo "lintVital" va in crash dentro firebase_core: lo saltiamo nelle build finali.
if [ -f android/app/build.gradle.kts ]; then
  grep -q checkReleaseBuilds android/app/build.gradle.kts || \
    printf '\nandroid {\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n}\n' >> android/app/build.gradle.kts
elif [ -f android/app/build.gradle ]; then
  grep -q checkReleaseBuilds android/app/build.gradle || \
    printf '\nandroid {\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n}\n' >> android/app/build.gradle
fi
# Google Play: Android 16 (API 36) e firma con la chiave di caricamento, se c'è.
if [ -f android/app/build.gradle.kts ]; then
  sed -i.bak -E 's/targetSdk = flutter\.targetSdkVersion/targetSdk = 36/' android/app/build.gradle.kts
  rm -f android/app/build.gradle.kts.bak
  grep -q 'create("upload")' android/app/build.gradle.kts || cat >> android/app/build.gradle.kts <<'KTS'

android {
    signingConfigs {
        create("upload") {
            val path = System.getenv("UPLOAD_KEYSTORE")
            if (path != null) {
                storeFile = file(path)
                storePassword = System.getenv("UPLOAD_STORE_PASSWORD")
                keyAlias = System.getenv("UPLOAD_KEY_ALIAS")
                keyPassword = System.getenv("UPLOAD_KEY_PASSWORD")
            }
        }
    }
    buildTypes {
        getByName("release") {
            if (System.getenv("UPLOAD_KEYSTORE") != null) {
                signingConfig = signingConfigs.getByName("upload")
            }
        }
    }
}
KTS
fi
grep -nE 'compileSdk|targetSdk|minSdk' android/app/build.gradle* || true
