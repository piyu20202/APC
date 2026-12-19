# Runs flutter pub get, then patches firebase_ai @internal / meta import bug.
# Prefer this over bare `flutter pub get` on Flutter 3.32 / Dart 3.8.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
flutter pub get
& "$PSScriptRoot\patch_firebase_ai_meta.ps1"
