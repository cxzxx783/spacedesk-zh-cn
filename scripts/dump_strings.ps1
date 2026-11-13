#requires -Version 5.1
param(
  [Parameter(Mandatory=$true)][string]$Src,
  [Parameter(Mandatory=$true)][string]$Dnlib,
  [Parameter(Mandatory=$true)][string]$Out
)
$ErrorActionPreference='Stop'
Add-Type -Path $Dnlib
$mod = [dnlib.DotNet.ModuleDefMD]::Load($Src)
$result = [ordered]@{}
foreach($t in $mod.GetTypes()){
  foreach($m in $t.Methods){
    if(-not $m.HasBody){ continue }
    $key = $t.FullName + '::' + $m.Name
    $arr = New-Object System.Collections.ArrayList
    foreach($ins in $m.Body.Instructions){
      if($ins.OpCode.Name -eq 'ldstr'){ [void]$arr.Add([string]$ins.Operand) }
    }
    if($arr.Count -gt 0){
      if($result.Contains($key)){
        $existing = $result[$key]
        $merged = New-Object System.Collections.ArrayList
        foreach($x in $existing){ [void]$merged.Add($x) }
        foreach($x in $arr){ [void]$merged.Add($x) }
        $result[$key] = @($merged)
      } else {
        $result[$key] = @($arr)
      }
    }
  }
}
$json = $result | ConvertTo-Json -Depth 5 -Compress
[System.IO.File]::WriteAllText($Out, $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host ("methods_with_strings=" + $result.Count)
Write-Host ("assembly_version=" + $mod.Assembly.Version)
$mod.Dispose()
