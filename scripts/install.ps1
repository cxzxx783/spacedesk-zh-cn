#requires -Version 5.1
<#
  install.ps1 - apply the Simplified Chinese patch to spacedesk Driver (Windows).

  Must run elevated (it writes into Program Files and restarts the tray app).

  Steps: verify build -> back up originals -> fetch dnlib if missing
         -> patch console (dnlib) -> patch tray (UTF-16LE) -> deploy -> restart tray
#>
param(
  [string]$InstallDir = "$env:ProgramFiles\datronicsoft\spacedesk",
  [switch]$NoRestart
)
$ErrorActionPreference = 'Stop'

$root        = Split-Path -Parent $PSScriptRoot
$planConsole = Join-Path $root 'plans\spacedeskConsole_v2.2.35.json'
$planTray    = Join-Path $root 'plans\spacedeskServiceTray_v2.2.35.json'
$dnlibPath   = Join-Path $root 'tools\dnlib\dnlib.dll'
$backupDir   = Join-Path $root 'backup'
$buildDir    = Join-Path $root 'build'

# SHA-256 of the official untranslated binaries for spacedesk Driver 2.2.35 (Win 11 x64)
$EXPECT_CONSOLE = '654A7E69295615958C5634F35FDFFC3DDA23F6E96DC6C2775B57C14D8B5A34FF'
$EXPECT_TRAY    = '5996E6B209A76732446E7B258CD73BB8F04441A8543111048E0D7727B743DD54'

$targetConsole = Join-Path $InstallDir 'spacedeskConsole.exe'
$targetTray    = Join-Path $InstallDir 'spacedeskServiceTray.exe'

function Test-Admin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  $pr = New-Object Security.Principal.WindowsPrincipal($id)
  return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if(-not (Test-Admin)){ throw 'Administrator privileges required. Right-click the .bat and choose "Run as administrator".' }
if(-not (Test-Path $targetConsole)){ throw "spacedesk not found at: $InstallDir" }
if(-not (Test-Path $targetTray)){ throw "spacedeskServiceTray.exe not found at: $InstallDir" }

New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
New-Item -ItemType Directory -Force -Path $buildDir  | Out-Null

# --- pick the source binary: prefer pristine backup, else the installed file ---
function Resolve-Source {
  param([string]$name, [string]$expectedHash, [string]$bakDir, [string]$installed)
  $bak = Join-Path $bakDir $name
  if(Test-Path $bak){
    $h = (Get-FileHash $bak -Algorithm SHA256).Hash.ToUpper()
    if($h -eq $expectedHash){ return $bak }
  }
  $h2 = (Get-FileHash $installed -Algorithm SHA256).Hash.ToUpper()
  if($h2 -eq $expectedHash){
    Copy-Item $installed $bak -Force
    return $bak
  }
  return $null
}

$srcConsole = Resolve-Source -name 'spacedeskConsole.exe'     -expectedHash $EXPECT_CONSOLE -bakDir $backupDir -installed $targetConsole
$srcTray    = Resolve-Source -name 'spacedeskServiceTray.exe' -expectedHash $EXPECT_TRAY    -bakDir $backupDir -installed $targetTray

if(-not $srcConsole -or -not $srcTray){
  Write-Host ''
  Write-Host '  BUILD NOT SUPPORTED' -ForegroundColor Red
  Write-Host '  The installed spacedesk build does not match version 2.2.35.'
  Write-Host "  Expected SHA-256 for spacedeskConsole.exe : $EXPECT_CONSOLE"
  Write-Host '  This patch only supports spacedesk Driver 2.2.35 (Windows 11 64-bit).'
  Write-Host '  Install that exact version first, then run again.'
  throw 'Version mismatch'
}
Write-Host '  [1/5] source binaries verified (spacedesk 2.2.35)'

# --- dnlib ---
if(-not (Test-Path $dnlibPath)){
  Write-Host '  [2/5] downloading dnlib from nuget.org ...'
  $ver = '4.5.0'
  $tmp = Join-Path $env:TEMP "dnlib.$ver.nupkg"
  $url = "https://api.nuget.org/v3-flatcontainer/dnlib/$ver/dnlib.$ver.nupkg"
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = [System.IO.Compression.ZipFile]::OpenRead($tmp)
  $entry = $zip.Entries | Where-Object { $_.FullName -eq 'lib/net45/dnlib.dll' }
  if(-not $entry){ $zip.Dispose(); throw 'dnlib.dll not found inside package' }
  New-Item -ItemType Directory -Force -Path (Split-Path $dnlibPath -Parent) | Out-Null
  [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dnlibPath, $true)
  $zip.Dispose()
  Remove-Item $tmp -Force -ErrorAction SilentlyContinue
} else {
  Write-Host '  [2/5] dnlib already present'
}

# --- patch ---
Write-Host '  [3/5] patching console ...'
$outConsole = Join-Path $buildDir 'spacedeskConsole.exe'
& (Join-Path $PSScriptRoot 'patch_console.ps1') -Src $srcConsole -Plan $planConsole -Dnlib $dnlibPath -Out $outConsole

Write-Host '  [4/5] patching tray ...'
$outTray = Join-Path $buildDir 'spacedeskServiceTray.exe'
& (Join-Path $PSScriptRoot 'patch_tray.ps1') -Src $srcTray -Plan $planTray -Out $outTray

# --- deploy ---
Write-Host '  [5/5] deploying ...'
foreach($p in @('spacedeskConsole','spacedeskServiceTray')){
  Get-Process -Name $p -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Milliseconds 800

Copy-Item $outConsole $targetConsole -Force
Copy-Item $outTray    $targetTray    -Force

$a = (Get-FileHash $outConsole -Algorithm SHA256).Hash
$b = (Get-FileHash $targetConsole -Algorithm SHA256).Hash
$c = (Get-FileHash $outTray -Algorithm SHA256).Hash
$d = (Get-FileHash $targetTray -Algorithm SHA256).Hash
if($a -ne $b -or $c -ne $d){ throw 'Deployment verification failed' }

if(-not $NoRestart){
  Start-Process -FilePath $targetTray
}

Write-Host ''
Write-Host '  DONE - spacedesk console UI is now in Simplified Chinese.' -ForegroundColor Green
