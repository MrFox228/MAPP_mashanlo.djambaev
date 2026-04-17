@echo off
REM ================================================================
REM EduTrack v2.0 Setup — Windows
REM ================================================================
echo === EduTrack v2.0 Setup ===

where flutter >nul 2>&1
if errorlevel 1 (
    echo ERROR: Flutter не найден. Установи: https://docs.flutter.dev/get-started/install
    exit /b 1
)

for /f "tokens=*" %%i in ('where flutter') do set FLUTTER_EXE=%%i
for %%i in ("%FLUTTER_EXE%") do set FLUTTER_BIN=%%~dpi
for %%i in ("%FLUTTER_BIN:~0,-1%") do set FLUTTER_ROOT=%%~dpi
set FLUTTER_ROOT=%FLUTTER_ROOT:~0,-1%

set ANDROID_SDK=%LOCALAPPDATA%\Android\Sdk

echo Flutter SDK: %FLUTTER_ROOT%
echo Android SDK: %ANDROID_SDK%

set SCRIPT_DIR=%~dp0
set SCRIPT_DIR=%SCRIPT_DIR:~0,-1%

(
echo flutter.sdk=%FLUTTER_ROOT%
echo sdk.dir=%ANDROID_SDK%
echo flutter.buildMode=debug
echo flutter.versionName=2.0.0
echo flutter.versionCode=2
) > "%SCRIPT_DIR%\android\local.properties"
echo [OK] local.properties настроен

set JAR_SRC=%FLUTTER_ROOT%\packages\flutter_tools\gradle\gradle-wrapper.jar
set JAR_DST=%SCRIPT_DIR%\android\gradle\wrapper\gradle-wrapper.jar

if exist "%JAR_SRC%" (
    copy "%JAR_SRC%" "%JAR_DST%" >nul
    echo [OK] gradle-wrapper.jar скопирован
) else (
    echo [!] gradle-wrapper.jar не найден автоматически
    echo     Скопируй вручную из Flutter SDK
)

cd /d "%SCRIPT_DIR%"
flutter pub get

echo.
echo === Готово! Запусти: flutter run ===
pause
