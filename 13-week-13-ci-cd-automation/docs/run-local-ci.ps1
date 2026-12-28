#requires -Version 5.1
<#
Ekuivalen lokal dari .github/workflows/flutter-ci.yml untuk Windows.
Menjalankan urutan yang sama: pub get, format, analyze --fatal-infos,
test --coverage, build APK, build AAB.

Pemakaian (dari folder mana pun):
    powershell -ExecutionPolicy Bypass -File docs/run-local-ci.ps1
#>
$ErrorActionPreference = 'Stop'

$projectRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..\07-week-7-clean-architecture\campus_notify')
Set-Location $projectRoot

function Invoke-CiStep {
    param(
        [string]$Label,
        [string]$Command,
        [string[]]$Arguments
    )
    Write-Host "==> $Label" -ForegroundColor Cyan
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Langkah gagal: $Label (exit code $LASTEXITCODE)"
    }
}

Write-Host '==> Tulis metadata build' -ForegroundColor Cyan
$versionLine = Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*(.+)$' | Select-Object -First 1
if (-not $versionLine) { throw 'Versi tidak ditemukan di pubspec.yaml' }
$version = $versionLine.Matches[0].Groups[1].Value.Trim()
$commit = (& git rev-parse HEAD 2>$null | Select-Object -First 1)
$ref = (& git rev-parse --abbrev-ref HEAD 2>$null | Select-Object -First 1)
@(
    "commit=$commit"
    "ref=$ref"
    "event=local"
    "run_id=local"
    "version=$version"
    "flutter=3.50.3"
) | Set-Content -Path 'build-info.txt' -Encoding UTF8
Get-Content 'build-info.txt'

Invoke-CiStep 'Ambil dependency' 'flutter' @('pub', 'get')
Invoke-CiStep 'Cek format' 'dart' @(
    'format', '--output=none', '--set-exit-if-changed',
    'lib', 'test', 'integration_test'
)
Invoke-CiStep 'Analisis statis' 'flutter' @('analyze', '--fatal-infos')
Invoke-CiStep 'Test + coverage' 'flutter' @('test', '--coverage')

# Workaround khusus Windows: pub cache di drive C: dan project di drive D:
# membuat cache incremental Kotlin gagal ditutup pada build release.
$androidArgs = @()
if ($env:OS -eq 'Windows_NT') {
    $androidArgs = @('--android-project-arg=kotlin.incremental=false')
}

Invoke-CiStep 'Build APK release' 'flutter' (@('build', 'apk', '--release') + $androidArgs)
Invoke-CiStep 'Build AAB release' 'flutter' (@('build', 'appbundle', '--release') + $androidArgs)

# Pastikan kedua artefak benar-benar dibuat (setara if-no-files-found: error).
$apk = 'build\app\outputs\flutter-apk\app-release.apk'
$aab = 'build\app\outputs\bundle\release\app-release.aab'
foreach ($artifact in @($apk, $aab)) {
    if (-not (Test-Path $artifact)) {
        throw "Artefak tidak ditemukan: $artifact"
    }
    Get-Item $artifact | Select-Object FullName, Length
}

Write-Host 'Semua langkah CI lokal selesai.' -ForegroundColor Green
