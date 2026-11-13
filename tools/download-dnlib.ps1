#requires -Version 5.1
<#
  download-dnlib.ps1
  Fetches dnlib (MIT, by 0xd4d) from nuget.org into tools\dnlib\dnlib.dll.

  install.ps1 does this automatically on first run; this script exists for people
  who want to prepare the folder manually or verify the download.
#>
param([string]$Version = '4.5.0')
$ErrorActionPreference = 'Stop'

$root  = Split-Path -Parent $PSScriptRoot
$dest  = Join-Path $root 'tools\dnlib\dnlib.dll'
$url   = "https://api.nuget.org/v3-flatcontainer/dnlib/$Version/dnlib.$Version.nupkg"
$tmp   = Join-Path $env:TEMP "dnlib.$Version.nupkg"

if(Test-Path $dest){
  Write-Host "dnlib already present: $dest"
  return
}

Write-Host "Downloading dnlib $Version ..."
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip   = [System.IO.Compression.ZipFile]::OpenRead($tmp)
$entry = $zip.Entries | Where-Object { $_.FullName -eq 'lib/net45/dnlib.dll' }
if(-not $entry){ $zip.Dispose(); throw 'lib/net45/dnlib.dll not found in package' }

New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
[System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $true)
$zip.Dispose()
Remove-Item $tmp -Force -ErrorAction SilentlyContinue

Write-Host "Saved: $dest ($((Get-Item $dest).Length) bytes)"
