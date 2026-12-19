# Patches firebase_ai live_session.dart to import package:meta/meta.dart.
# Needed on Flutter 3.32 / Dart 3.8 because foundation does not export @internal.
# Run after `flutter pub get` if AI tests fail with "Undefined name 'internal'".

$ErrorActionPreference = 'Stop'
$roots = Get-ChildItem "$env:LOCALAPPDATA\Pub\Cache\hosted\pub.dev" -Directory -Filter 'firebase_ai-*'
foreach ($root in $roots) {
  $file = Join-Path $root.FullName 'lib\src\live_session.dart'
  if (-not (Test-Path $file)) { continue }
  $content = Get-Content $file -Raw
  if ($content -match "package:meta/meta.dart") {
    Write-Host "Already patched: $($root.Name)"
    continue
  }
  if ($content -notmatch "import 'package:flutter/foundation.dart';") {
    Write-Host "Skip (unexpected format): $($root.Name)"
    continue
  }
  $patched = $content -replace "import 'package:flutter/foundation.dart';", "import 'package:flutter/foundation.dart';`r`nimport 'package:meta/meta.dart';"
  Set-Content -Path $file -Value $patched -NoNewline
  Write-Host "Patched: $($root.Name)"
}
