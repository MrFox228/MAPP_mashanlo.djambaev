#!/usr/bin/env bash
# ================================================================
# EduTrack v2.0 — Setup Script
# Запусти ОДИН РАЗ после распаковки: chmod +x setup.sh && ./setup.sh
# ================================================================
set -e
echo "=== EduTrack v2.0 Setup ==="

if ! command -v flutter &>/dev/null; then
  echo "ERROR: Flutter не найден. Установи: https://docs.flutter.dev/get-started/install"
  exit 1
fi

FLUTTER_EXE=$(which flutter)
FLUTTER_BIN=$(dirname "$FLUTTER_EXE")
FLUTTER_ROOT=$(dirname "$FLUTTER_BIN")
ANDROID_SDK="${ANDROID_HOME:-${HOME}/Android/Sdk}"

echo "Flutter SDK: $FLUTTER_ROOT"
echo "Android SDK: $ANDROID_SDK"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

cat > "$SCRIPT_DIR/android/local.properties" << EOF
flutter.sdk=$FLUTTER_ROOT
sdk.dir=$ANDROID_SDK
flutter.buildMode=debug
flutter.versionName=2.0.0
flutter.versionCode=2
EOF
echo "✓ local.properties настроен"

JAR_SRC="$FLUTTER_ROOT/packages/flutter_tools/gradle/gradle-wrapper.jar"
JAR_DST="$SCRIPT_DIR/android/gradle/wrapper/gradle-wrapper.jar"
if [ -f "$JAR_SRC" ]; then
  cp "$JAR_SRC" "$JAR_DST"
  echo "✓ gradle-wrapper.jar скопирован"
else
  CACHED=$(find ~/.gradle -name "gradle-wrapper.jar" 2>/dev/null | head -1)
  if [ -n "$CACHED" ]; then
    cp "$CACHED" "$JAR_DST"
    echo "✓ gradle-wrapper.jar найден в кэше"
  else
    echo "⚠ gradle-wrapper.jar не найден. Запусти: gradle wrapper --gradle-version 7.6.3"
  fi
fi

cd "$SCRIPT_DIR"
flutter pub get
echo ""
echo "=== Готово! Запусти: flutter run ==="
