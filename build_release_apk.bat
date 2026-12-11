@echo off
setlocal
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter SDK not found. Install Flutter and add flutter\bin to PATH.
  exit /b 1
)
if not exist android (
  flutter create --platforms=android --org com.asifsial.modbus .
  if errorlevel 1 exit /b 1
)
flutter pub get
if errorlevel 1 exit /b 1
flutter analyze
if errorlevel 1 exit /b 1
flutter build apk --release
if errorlevel 1 exit /b 1
echo APK: build\app\outputs\flutter-apk\app-release.apk
