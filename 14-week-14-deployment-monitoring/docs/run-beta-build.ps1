param(
    [switch]$SkipBuild,
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"
$project = (Resolve-Path (Join-Path $PSScriptRoot "..\..\07-week-7-clean-architecture\campus_notify")).Path
Set-Location $project

function Invoke-Step {
    param([string]$Label, [scriptblock]$Action)
    Write-Host ""
    Write-Host "=== $Label ===" -ForegroundColor Cyan
    & $Action
    if ($LASTEXITCODE -ne 0) {
        throw "Langkah gagal: $Label (exit $LASTEXITCODE)"
    }
}

if (-not $SkipTests) {
    Invoke-Step "flutter pub get" { flutter pub get }
    Invoke-Step "dart format" {
        dart format --output=none --set-exit-if-changed lib test integration_test
    }
    Invoke-Step "flutter analyze --fatal-infos" { flutter analyze --fatal-infos }
    Invoke-Step "flutter test --coverage" { flutter test --coverage }
}

if (-not $SkipBuild) {
    # Workaround Windows: cache Gradle di C:, project di D:.
    Invoke-Step "flutter build appbundle --release" {
        flutter build appbundle --release --android-project-arg=kotlin.incremental=false
    }
    Invoke-Step "flutter build apk --release" {
        flutter build apk --release --android-project-arg=kotlin.incremental=false
    }
}

$version = (Select-String -Path "pubspec.yaml" -Pattern "^version:\s*(.+)$" |
    Select-Object -First 1).Matches[0].Groups[1].Value.Trim()
$commit = (git rev-parse HEAD | Select-Object -First 1)
$ref = (git rev-parse --abbrev-ref HEAD | Select-Object -First 1)
$dirty = if (git status --porcelain) { "true" } else { "false" }
$flutter = (flutter --version | Select-Object -First 1)

@(
    "commit=$commit"
    "ref=$ref"
    "event=local-beta-candidate"
    "build_info_version=$version"
    "working_tree_dirty=$dirty"
    "flutter=$flutter"
) | Set-Content -Path "build-info.txt" -Encoding UTF8

$apk = Join-Path $project "build\app\outputs\flutter-apk\app-release.apk"
$aab = Join-Path $project "build\app\outputs\bundle\release\app-release.aab"
$rows = @()
foreach ($file in @($apk, $aab)) {
    if (Test-Path $file) {
        $item = Get-Item $file
        $hash = (Get-FileHash $file -Algorithm SHA256).Hash
        $rows += [pscustomobject]@{
            File = $item.Name
            Bytes = $item.Length
            SHA256 = $hash
        }
    }
}

Write-Host ""
Write-Host "=== Metadata kandidat beta ===" -ForegroundColor Cyan
Get-Content "build-info.txt"
if ($rows.Count -gt 0) {
    $rows | Format-Table -AutoSize
} else {
    Write-Host "Artefak belum ada (jalankan tanpa -SkipBuild)."
}
