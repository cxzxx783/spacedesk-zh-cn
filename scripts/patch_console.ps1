#requires -Version 5.1
<#
  patch_console.ps1
  Rewrites UI strings in spacedeskConsole.exe (a .NET/WPF assembly)
  by replacing ldstr operands, located by "Type::Method + index of ldstr".

  The plan file maps: { "Namespace.Type::Method": { "<ldstr index>": "<translation>" } }

  Usage:
    .\patch_console.ps1 -Src <original.exe> -Plan <plan.json> -Dnlib <dnlib.dll> -Out <out.exe>
#>
param(
  [Parameter(Mandatory=$true)][string]$Src,
  [Parameter(Mandatory=$true)][string]$Plan,
  [Parameter(Mandatory=$true)][string]$Dnlib,
  [Parameter(Mandatory=$true)][string]$Out
)
$ErrorActionPreference = 'Stop'

if(-not (Test-Path $Src))   { throw "Source not found: $Src" }
if(-not (Test-Path $Plan))  { throw "Plan not found: $Plan" }
if(-not (Test-Path $Dnlib)) { throw "dnlib not found: $Dnlib" }

Add-Type -Path $Dnlib
$json = [System.IO.File]::ReadAllText($Plan, [System.Text.Encoding]::UTF8) | ConvertFrom-Json

$usedKeys = New-Object 'System.Collections.Generic.HashSet[string]'
$mod = [dnlib.DotNet.ModuleDefMD]::Load($Src)

$replaced = 0
$methHit  = 0

foreach($type in $mod.GetTypes()){
  foreach($m in $type.Methods){
    if(-not $m.HasBody){ continue }
    $key  = $type.FullName + '::' + $m.Name
    $prop = $json.PSObject.Properties[$key]
    if($null -eq $prop){ continue }

    $mp = $prop.Value
    $methHit++
    [void]$usedKeys.Add($key)

    $idx = 0
    foreach($ins in $m.Body.Instructions){
      if($ins.OpCode.Name -eq 'ldstr'){
        $pp = $mp.PSObject.Properties[$idx.ToString()]
        if($null -ne $pp){
          $ins.Operand = [string]$pp.Value
          $replaced++
        }
        $idx++
      }
    }
  }
}

$outDir = Split-Path $Out -Parent
if($outDir -and -not (Test-Path $outDir)){ New-Item -ItemType Directory -Force -Path $outDir | Out-Null }

$mod.Write($Out)
$ver = $mod.Assembly.Version.ToString()
$mod.Dispose()

$planKeys = $json.PSObject.Properties | ForEach-Object { $_.Name }
$missing  = $planKeys | Where-Object { -not $usedKeys.Contains($_) }

Write-Host "  assembly version : $ver"
Write-Host "  methods matched  : $methHit / $($planKeys.Count)"
Write-Host "  strings replaced : $replaced"

if($missing.Count -gt 0){
  Write-Host "  WARNING: $($missing.Count) method(s) in plan were not found:"
  $missing | ForEach-Object { Write-Host "    $_" }
}
if($replaced -lt 1){ throw "Nothing was replaced - plan does not match this build." }
