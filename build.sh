#!/usr/bin/env bash
# Reproducible no-Gradle build: aapt2 -> javac -> d8 -> zipalign -> apksigner.
# Toolchain defaults to the one already on this machine (SessionBridge's);
# override JAVA_HOME / ANDROID_SDK to use your own.
set -euo pipefail
cd "$(dirname "$0")"

export JAVA_HOME="${JAVA_HOME:-$HOME/workspace/sessionbridge/toolchain/jdk}"
export PATH="$JAVA_HOME/bin:$PATH"
ANDROID_SDK="${ANDROID_SDK:-$HOME/workspace/sessionbridge/toolchain/android-sdk}"
BUILD_TOOLS="$ANDROID_SDK/build-tools/35.0.0"
ANDROID_JAR="$ANDROID_SDK/platforms/android-35/android.jar"
OUT="build"
APK_UNSIGNED="$OUT/openview-unsigned.apk"
APK_ALIGNED="$OUT/openview-aligned.apk"
APK_FINAL="$OUT/openview-1.1.0.apk"
KEYSTORE="openview.keystore"

rm -rf "$OUT"
mkdir -p "$OUT/classes" "$OUT/dex" "$OUT/compiled-res"

echo "== aapt2 compile + link =="
"$BUILD_TOOLS/aapt2" compile --dir res -o "$OUT/compiled-res/"
"$BUILD_TOOLS/aapt2" link \
    -o "$APK_UNSIGNED" \
    -I "$ANDROID_JAR" \
    --manifest AndroidManifest.xml \
    -A assets \
    --java "$OUT/gen" \
    "$OUT"/compiled-res/*.flat

echo "== javac =="
find src "$OUT/gen" -name '*.java' > "$OUT/sources.txt"
"$JAVA_HOME/bin/javac" -source 8 -target 8 \
    -bootclasspath "$ANDROID_JAR" \
    -d "$OUT/classes" @"$OUT/sources.txt"

echo "== d8 =="
"$BUILD_TOOLS/d8" --lib "$ANDROID_JAR" --min-api 26 \
    --output "$OUT/dex" $(find "$OUT/classes" -name '*.class')

echo "== add dex, align, sign =="
(cd "$OUT/dex" && zip -q "../$(basename "$APK_UNSIGNED")" classes.dex)
"$BUILD_TOOLS/zipalign" -f -p 4 "$APK_UNSIGNED" "$APK_ALIGNED"

if [ ! -f "$KEYSTORE" ]; then
    "$JAVA_HOME/bin/keytool" -genkeypair -v \
        -keystore "$KEYSTORE" -alias openview \
        -keyalg RSA -keysize 2048 -validity 10000 \
        -storepass android -keypass android \
        -dname "CN=OpenView, OU=Personal, O=Hame, C=PK"
fi

"$BUILD_TOOLS/apksigner" sign \
    --ks "$KEYSTORE" --ks-key-alias openview \
    --ks-pass pass:android --key-pass pass:android \
    --out "$APK_FINAL" "$APK_ALIGNED"

echo "== verify =="
"$BUILD_TOOLS/apksigner" verify --verbose "$APK_FINAL"
"$BUILD_TOOLS/aapt2" dump badging "$APK_FINAL" | grep -E "^(package|minSdkVersion|targetSdkVersion|application-label:)" || true
sha256sum "$APK_FINAL"
ls -l "$APK_FINAL"
echo "BUILD OK: $APK_FINAL"
