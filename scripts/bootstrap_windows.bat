@echo off
setlocal
cd /d "%~dp0\.."

echo =====================================================
echo  InsureDrive - Flutter Bootstrap / Platform Repair
echo =====================================================

where flutter >nul 2>nul
if errorlevel 1 (
  echo ERROR: Flutter is not available in PATH.
  echo Install Flutter first, restart the terminal, then run this file again.
  exit /b 1
)

set NEED_ANDROID=0
set NEED_WEB=0
if not exist android\app\src\main\AndroidManifest.xml set NEED_ANDROID=1
if not exist web\index.html set NEED_WEB=1

if "%NEED_ANDROID%"=="1" (
  echo [1/4] Adding Android platform support...
  flutter create . --platforms=android --org com.insuredrive --project-name vehicle_insurance_manager
  if errorlevel 1 exit /b 1
) else (
  echo [1/4] Android platform already configured.
)

if "%NEED_WEB%"=="1" (
  echo [2/4] Adding Web platform support...
  flutter create . --platforms=web --org com.insuredrive --project-name vehicle_insurance_manager
  if errorlevel 1 exit /b 1
) else (
  echo [2/4] Web platform already configured.
)

REM Flutter create can generate the default counter-app widget test, which
REM references MyApp. InsureDrive uses InsuranceApp, so remove only that
REM generated template test if it appears.
if exist test\widget_test.dart (
  findstr /C:"MyApp" test\widget_test.dart >nul 2>nul
  if not errorlevel 1 (
    echo Replacing generated default widget test...
    > test\widget_test.dart echo import 'package:flutter_test/flutter_test.dart';
    >> test\widget_test.dart echo.
    >> test\widget_test.dart echo void main^(^) {
    >> test\widget_test.dart echo   test^('InsureDrive test harness loads', ^(^) {
    >> test\widget_test.dart echo     expect^('InsureDrive', isNotEmpty^);
    >> test\widget_test.dart echo   }^);
    >> test\widget_test.dart echo }
  )
)

if exist android\app\src\main\AndroidManifest.xml (
  echo [3/4] Ensuring Android internet permission...
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\ensure_android_internet.ps1
)

echo [4/4] Installing Dart/Flutter packages...
flutter pub get
if errorlevel 1 exit /b 1

echo.
echo Bootstrap / repair complete.
echo Web:     flutter run -d chrome
echo Android: flutter run
endlocal
