param(
    [string]$AppPath = (Join-Path $PSScriptRoot "..\..\07-week-7-clean-architecture\campus_notify"),
    [string]$BuildTools = "C:\Android\build-tools\36.0.0"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$app = (Resolve-Path $AppPath).Path
$apk = Join-Path $app "build\app\outputs\flutter-apk\app-release.apk"
$aab = Join-Path $app "build\app\outputs\bundle\release\app-release.aab"
$aapt = Join-Path $BuildTools "aapt.exe"
$apksigner = Join-Path $BuildTools "apksigner.bat"

foreach ($tool in @($aapt, $apksigner)) {
    if (-not (Test-Path $tool)) { throw "Tool tidak ditemukan: $tool" }
}
foreach ($artifact in @($apk, $aab)) {
    if (-not (Test-Path $artifact)) {
        Write-Output "FAIL: artefak belum ada: $artifact"
        exit 1
    }
}

$failures = @()
function Check {
    param([string]$Label, [bool]$Ok)
    $status = if ($Ok) { "PASS" } else { "FAIL" }
    if (-not $Ok) { $script:failures += $Label }
    Write-Output ("  [{0}] {1}" -f $status, $Label)
}

Write-Output "APLIKASI: campus_notify (com.aryanzudaf.campus_notify)"
if (Test-Path (Join-Path $app "build-info.txt")) {
    Get-Content (Join-Path $app "build-info.txt") | ForEach-Object {
        if ($_ -match "^build_info_version=") { Write-Output ("VERSI BUILD: " + $_.Substring(19)) }
    }
}
Write-Output ""

Write-Output "ARTEFAK:"
foreach ($artifact in @($aab, $apk)) {
    $item = Get-Item $artifact
    $hash = (Get-FileHash $artifact -Algorithm SHA256).Hash
    Write-Output ("  {0}  {1} byte  {2}" -f $item.Name, $item.Length, $hash)
}
Write-Output ""

$badging = (& $aapt dump badging $apk) -join "`n"
$versionOk = $badging -match "versionCode='4' versionName='1\.2\.0'"
$sdkOk = ($badging -match "sdkVersion:'24'") -and ($badging -match "targetSdkVersion:'36'")
Write-Output "METADATA APK:"
Check "versionCode=4 / versionName=1.2.0" $versionOk
Check "minSdk 24 / targetSdk 36" $sdkOk
($badging -split "`n" | Where-Object { $_ -match "^package:|^sdkVersion|^targetSdkVersion|^application-label:" }) |
    ForEach-Object { Write-Output ("  " + $_.Trim()) }
Write-Output ""

$permissions = (& $aapt dump permissions $apk) -join "`n"
Write-Output "IZIN APK:"
Check "INTERNET ada" ($permissions -match "android\.permission\.INTERNET")
Check "AD_ID / ACCESS_ADSERVICES tidak ada" (-not ($permissions -match "AD_ID|ACCESS_ADSERVICES"))
($permissions -split "`n" | Where-Object { $_ -match "^uses-permission:" }) |
    ForEach-Object { Write-Output ("  " + $_.Trim()) }
Write-Output ""

$manifestTree = (& $aapt dump xmltree $apk AndroidManifest.xml) -join "`n"
Write-Output "HARDENING MANIFEST (APK):"
Check "allowBackup=false" ($manifestTree -match "allowBackup\([^\)]*\)=\(type 0x12\)0x0")
Check "fullBackupContent=false" ($manifestTree -match "fullBackupContent\([^\)]*\)=\(type 0x12\)0x0")
Check "usesCleartextTraffic=false" ($manifestTree -match "usesCleartextTraffic\([^\)]*\)=\(type 0x12\)0x0")
Check "networkSecurityConfig terpasang" ($manifestTree -match "networkSecurityConfig\([^\)]*\)=@")

$xmlEntries = & $aapt list $apk | Where-Object { $_ -match "^res/.*\.xml$" }
$networkTree = ""
$networkEntry = ""
foreach ($entry in $xmlEntries) {
    $tree = (& $aapt dump xmltree $apk $entry 2>$null) -join "`n"
    if ($tree -match "network-security-config") {
        $networkTree = $tree
        $networkEntry = $entry
        break
    }
}
Check "network_security_config cleartext=false" ($networkTree -match "cleartextTrafficPermitted=\(type 0x12\)0x0")
if ($networkEntry) { Write-Output ("  resource terkompilasi: " + $networkEntry) }
Write-Output ""

$zip = [System.IO.Compression.ZipFile]::OpenRead($aab)
$entries = @($zip.Entries | ForEach-Object { $_.FullName })
$zip.Dispose()
Write-Output "ISI AAB:"
Check "base/manifest/AndroidManifest.xml ada" ($entries -contains "base/manifest/AndroidManifest.xml")
Check "base/res/xml/network_security_config.xml ada" ($entries -contains "base/res/xml/network_security_config.xml")
Write-Output ""

$symbols = @(Get-ChildItem (Join-Path $app "build\symbols") -File -ErrorAction SilentlyContinue)
Write-Output "SIMBOL OBFUSCATION:"
Check "3 file symbols (arm, arm64, x64)" ($symbols.Count -ge 3)
$symbols | ForEach-Object { Write-Output ("  {0}  {1} byte" -f $_.Name, $_.Length) }
Write-Output ""

$cert = (& $apksigner verify --print-certs $apk 2>&1) -join "`n"
Write-Output "SIGNING:"
if ($cert -match "CN=Android Debug") {
    Write-Output "  [WARN] Android Debug certificate - belum layak publikasi/Play Store"
} else {
    Write-Output "  [INFO] sertifikat non-debug terdeteksi"
}
($cert -split "`n" | Where-Object { $_ -match "certificate DN|SHA-256 digest" }) |
    ForEach-Object { Write-Output ("  " + $_.Trim()) }
Write-Output ""

if ($failures.Count -gt 0) {
    Write-Output "RESULT: FAIL ($($failures.Count) pemeriksaan gagal)"
    exit 1
}
Write-Output "RESULT: PASS (lokal; signing masih debug key)"
