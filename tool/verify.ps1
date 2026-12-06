# Run from any directory: powershell -File tool/verify.ps1
param([switch]$BuildAndroid)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    flutter pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'Dependency verification failed.' }
    dart format --output=none --set-exit-if-changed lib test
    if ($LASTEXITCODE -ne 0) { throw 'Dart formatting needs updating.' }
    flutter analyze --fatal-infos --fatal-warnings
    if ($LASTEXITCODE -ne 0) { throw 'Static analysis failed.' }
    flutter test
    if ($LASTEXITCODE -ne 0) { throw 'Regression tests failed.' }
    if ($BuildAndroid) {
        flutter build apk --debug
        if ($LASTEXITCODE -ne 0) { throw 'Android build failed.' }
    }
} finally {
    Pop-Location
}
