#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo "====================================================="
echo " InsureDrive - Flutter Bootstrap for macOS/Linux"
echo "====================================================="

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: Flutter is not available in PATH. Install Flutter first."
  exit 1
fi

if [ ! -d android ]; then
  echo "[1/3] Backing up starter source..."
  rm -rf .starter_backup
  mkdir -p .starter_backup
  cp -R lib .starter_backup/lib
  cp pubspec.yaml analysis_options.yaml .starter_backup/

  echo "[2/3] Generating Android/iOS/Web platform folders..."
  flutter create --platforms=android,ios,web --org com.insuredrive --project-name vehicle_insurance_manager .

  rm -rf lib
  cp -R .starter_backup/lib ./lib
  cp .starter_backup/pubspec.yaml .starter_backup/analysis_options.yaml ./
  rm -rf .starter_backup
fi

echo "[3/3] Installing Dart/Flutter packages..."
flutter pub get

echo "Bootstrap complete. Run: flutter run"
