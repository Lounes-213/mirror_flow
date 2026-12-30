# MirrorFlow - One-Click Portable Windows Builder
# Builds a standalone dist\MirrorFlow-Windows\ folder containing mirror_flow.exe
# with scrcpy + adb bundled directly inside so users can run it immediately.

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ProjectRoot

Write-Host "=== MirrorFlow Portable Windows Build ===" -ForegroundColor Cyan

# 1. Check Developer Mode
$dm = Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock" -ErrorAction SilentlyContinue
if ($dm.AllowDevelopmentWithoutDevLicense -ne 1) {
  Write-Host "[!] Windows Developer Mode is OFF (required for Flutter plugin symlinks)." -ForegroundColor Yellow
  Write-Host "    Enable it via: start ms-settings:developers" -ForegroundColor Yellow
  exit 1
}

# 2. Check Visual Studio C++ Build Tools
$vsWhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$hasCpp = $false
if (Test-Path $vsWhere) {
  $vsPath = & $vsWhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
  if ($vsPath) { $hasCpp = $true }
}
if (-not $hasCpp) {
  Write-Host "[!] Visual Studio C++ Build Tools not found." -ForegroundColor Yellow
  Write-Host "    Install 'Desktop development with C++' workload from Visual Studio 2022 Community/Build Tools." -ForegroundColor Yellow
  Write-Host "    OR push this repo to GitHub to build mirror_flow-windows.zip automatically via GitHub Actions!" -ForegroundColor Cyan
  exit 1
}

# 3. Ensure bundled scrcpy + adb exist
$scrcpyDir = Join-Path $ProjectRoot "tools\windows\scrcpy"
if (-not (Test-Path (Join-Path $scrcpyDir "scrcpy.exe"))) {
  Write-Host "[*] Downloading latest official Genymobile/scrcpy Windows x64..." -ForegroundColor Cyan
  $release = Invoke-RestMethod -Uri "https://api.github.com/repos/Genymobile/scrcpy/releases/latest" -Headers @{ "User-Agent" = "MirrorFlow-Builder" }
  $asset = $release.assets | Where-Object { $_.name -match "win64.*\.zip$" } | Select-Object -First 1
  if (-not $asset) { throw "Could not locate win64 zip in latest scrcpy release." }

  New-Item -ItemType Directory -Force -Path (Join-Path $ProjectRoot "tools\windows") | Out-Null
  $zip = Join-Path $ProjectRoot "tools\windows\scrcpy-win64.zip"
  $tmp = Join-Path $ProjectRoot "tools\windows\tmp"
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip
  if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
  Expand-Archive -Path $zip -DestinationPath $tmp -Force
  $inner = Get-ChildItem -Path $tmp -Directory | Select-Object -First 1
  Move-Item -Path $inner.FullName -Destination $scrcpyDir
  Remove-Item -Recurse -Force $tmp, $zip
}

# 4. Build Flutter Windows Release
Write-Host "[*] Running flutter pub get..." -ForegroundColor Cyan
flutter pub get
Write-Host "[*] Building mirror_flow.exe (Release)..." -ForegroundColor Cyan
flutter build windows --release

# 5. Package portable dist folder
$ReleaseDir = Join-Path $ProjectRoot "build\windows\x64\runner\Release"
$DistDir = Join-Path $ProjectRoot "dist\MirrorFlow-Windows"
if (Test-Path $DistDir) { Remove-Item -Recurse -Force $DistDir }
New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
Copy-Item -Path "$ReleaseDir\*" -Destination $DistDir -Recurse -Force

# Guarantee scrcpy sits beside mirror_flow.exe
if (-not (Test-Path (Join-Path $DistDir "scrcpy\scrcpy.exe"))) {
  Copy-Item -Path $scrcpyDir -Destination (Join-Path $DistDir "scrcpy") -Recurse -Force
}

$ExePath = Join-Path $DistDir "mirror_flow.exe"
$ZipPath = Join-Path $ProjectRoot "dist\MirrorFlow-Windows.zip"
if (Test-Path $ZipPath) { Remove-Item -Force $ZipPath }
Compress-Archive -Path "$DistDir\*" -DestinationPath $ZipPath -Force

Write-Host ""
Write-Host "=== SUCCESS! MirrorFlow is ready to run directly ===" -ForegroundColor Green
Write-Host "Executable : $ExePath"
Write-Host "Bundled    : $(Join-Path $DistDir 'scrcpy\scrcpy.exe')"
Write-Host "Portable   : $ZipPath"
