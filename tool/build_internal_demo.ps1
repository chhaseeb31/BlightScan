# Run from PowerShell with Flutter, Dart and Android SDK on PATH.
# Set -Release only with the project's correct local release-signing configuration.
param([switch]$Release)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
function Invoke-Checked([scriptblock]$Command) {
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "Command failed (exit $LASTEXITCODE): $Command" }
}
try {
    Invoke-Checked { flutter --version }
    Invoke-Checked { flutter doctor -v }
    Invoke-Checked { flutter pub get }
    Invoke-Checked { dart format lib test integration_test }
    Invoke-Checked { flutter analyze --fatal-infos --fatal-warnings }
    Invoke-Checked { flutter test }
    Invoke-Checked { flutter build apk --debug --dart-define=DEMO_MODE=false }
    Get-FileHash build/app/outputs/flutter-apk/app-debug.apk -Algorithm SHA256
    if ($Release) {
        if (-not (Test-Path android/key.properties)) {
            throw 'Release signing is not configured. Debug APK was built; configure your existing release key first.'
        }
        Invoke-Checked { flutter build apk --release --dart-define=DEMO_MODE=false }
        Get-FileHash build/app/outputs/flutter-apk/app-release.apk -Algorithm SHA256
    }
} finally {
    Pop-Location
}
