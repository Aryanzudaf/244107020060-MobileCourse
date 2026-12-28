param(
    [string]$AppPath = (Join-Path $PSScriptRoot "..\..\07-week-7-clean-architecture\campus_notify")
)

$ErrorActionPreference = "Stop"
$app = (Resolve-Path $AppPath).Path
Write-Output "App: $app"
Write-Output ""

$secretPatterns = @(
    @{ Name = "Google API key"; Pattern = 'AIza[0-9A-Za-z_\-]{35}' },
    @{ Name = "Private key block"; Pattern = '-----BEGIN [A-Z ]*PRIVATE KEY-----' },
    @{ Name = "AWS access key"; Pattern = 'AKIA[0-9A-Z]{16}' },
    @{ Name = "GitHub token"; Pattern = 'ghp_[A-Za-z0-9]{36}' },
    @{ Name = "OpenAI-style key"; Pattern = 'sk-[A-Za-z0-9]{20,}' },
    @{ Name = "Slack token"; Pattern = 'xox[baprs]-[A-Za-z0-9-]{10,}' }
)

$scanFiles = @()
foreach ($rel in @("lib", "android\app\src\main", "web")) {
    $dir = Join-Path $app $rel
    if (Test-Path $dir) {
        $scanFiles += Get-ChildItem $dir -Recurse -File |
            Where-Object { $_.Extension -in ".dart", ".kt", ".xml", ".json", ".html", ".js" }
    }
}
foreach ($rel in @("pubspec.yaml", "ios\Runner\Info.plist")) {
    $file = Join-Path $app $rel
    if (Test-Path $file) { $scanFiles += Get-Item $file }
}

$secretFindings = @()
foreach ($file in $scanFiles) {
    $content = Get-Content $file.FullName -Raw -ErrorAction SilentlyContinue
    if ($null -eq $content) { continue }
    foreach ($p in $secretPatterns) {
        if ($content -match $p.Pattern) {
            $secretFindings += ("{0} :: {1}" -f $file.FullName, $p.Name)
        }
    }
}

if ($secretFindings.Count -eq 0) {
    Write-Output "SECRET SCAN: 0 kandidat secret pada $($scanFiles.Count) file"
} else {
    Write-Output "SECRET SCAN: $($secretFindings.Count) kandidat"
    $secretFindings | ForEach-Object { Write-Output "  $_" }
}
Write-Output ""

$manifestPath = Join-Path $app "android\app\src\main\AndroidManifest.xml"
$manifest = Get-Content $manifestPath -Raw
$manifestChecks = @(
    @{ Name = "allowBackup=false"; Ok = ($manifest -match 'android:allowBackup="false"') },
    @{ Name = "fullBackupContent=false"; Ok = ($manifest -match 'android:fullBackupContent="false"') },
    @{ Name = "usesCleartextTraffic=false"; Ok = ($manifest -match 'android:usesCleartextTraffic="false"') },
    @{ Name = "networkSecurityConfig"; Ok = ($manifest -match 'android:networkSecurityConfig="@xml/network_security_config"') }
)
$networkConfig = Join-Path $app "android\app\src\main\res\xml\network_security_config.xml"
$networkOk = (Test-Path $networkConfig) -and
    ((Get-Content $networkConfig -Raw) -match 'cleartextTrafficPermitted="false"')
$mainActivity = Join-Path $app "android\app\src\main\kotlin\com\aryanzudaf\campus_notify\MainActivity.kt"
$mainActivityOk = (Test-Path $mainActivity) -and
    ((Get-Content $mainActivity -Raw) -match 'FLAG_SECURE') -and
    ((Get-Content $mainActivity -Raw) -match 'campus_notify/security')
$manifestChecks += @{ Name = "network_security_config menolak cleartext"; Ok = $networkOk }
$manifestChecks += @{ Name = "MainActivity memakai FLAG_SECURE + channel keamanan"; Ok = $mainActivityOk }

$infoPlist = Join-Path $app "ios\Runner\Info.plist"
$atsOk = (-not (Test-Path $infoPlist)) -or
    -not ((Get-Content $infoPlist -Raw) -match 'NSAllowsArbitraryLoads|NSExceptionAllowsInsecureHTTPLoads')
$manifestChecks += @{ Name = "iOS ATS tanpa pengecualian cleartext"; Ok = $atsOk }

Write-Output "MANIFEST CHECKS:"
$manifestFailed = $false
foreach ($c in $manifestChecks) {
    $label = if ($c.Ok) { "PASS" } else { "FAIL" }
    if (-not $c.Ok) { $manifestFailed = $true }
    Write-Output ("  [{0}] {1}" -f $label, $c.Name)
}
Write-Output ""

$wiringChecks = @(
    @{ Name = "buildApiClient memanggil hardenDio"; Path = "lib\features\auth\data\api_client.dart" },
    @{ Name = "AiChatRepositoryImpl memanggil hardenDio"; Path = "lib\features\ai_chat\data\ai_chat_repository_impl.dart" },
    @{ Name = "main memanggil ScreenProtection.enable"; Path = "lib\main.dart" }
)
Write-Output "WIRING CHECKS:"
$wiringFailed = $false
foreach ($c in $wiringChecks) {
    $file = Join-Path $app $c.Path
    $needle = if ($c.Name -like "*ScreenProtection*") { "ScreenProtection.enable" } else { "hardenDio" }
    $ok = (Test-Path $file) -and ((Get-Content $file -Raw) -match [regex]::Escape($needle))
    $label = if ($ok) { "PASS" } else { "FAIL" }
    if (-not $ok) { $wiringFailed = $true }
    Write-Output ("  [{0}] {1}" -f $label, $c.Name)
}
Write-Output ""

$httpMatches = @()
$libDir = Join-Path $app "lib"
foreach ($file in Get-ChildItem $libDir -Recurse -File -Filter *.dart) {
    $lineNo = 0
    foreach ($line in Get-Content $file.FullName) {
        $lineNo++
        if ($line -match 'http://') {
            $httpMatches += ("{0}:{1}: {2}" -f $file.Name, $lineNo, $line.Trim())
        }
    }
}
Write-Output "CLEARTEXT URL DI LIB: $($httpMatches.Count)"
$httpMatches | ForEach-Object { Write-Output "  $_" }
Write-Output ""

if ($secretFindings.Count -gt 0 -or $manifestFailed -or $wiringFailed -or $httpMatches.Count -gt 0) {
    Write-Output "RESULT: FAIL"
    exit 1
}
Write-Output "RESULT: PASS"
