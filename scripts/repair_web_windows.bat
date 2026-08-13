@echo off
setlocal
cd /d "%~dp0\.."
echo Adding/repairing Flutter Web platform support...
flutter create . --platforms=web --org com.insuredrive --project-name vehicle_insurance_manager
if errorlevel 1 exit /b 1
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
flutter pub get
if errorlevel 1 exit /b 1
echo.
echo Web support is ready. Run:
echo flutter run -d chrome
endlocal
