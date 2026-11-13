#requires -Version 5.1
<#
  patch_tray.ps1
  Replaces UTF-16LE strings inside spacedeskServiceTray.exe (native C++).

  Two storage forms are handled differently:
    - .rdata string constants: a shorter translation is padded with 0x0000
      (the terminator simply lands earlier, still valid).
    - .rsrc dialog templates / string tables: these are parsed sequentially and
      DWORD-aligned, so a shorter string would shift every following control.
      Those translations are padded with half-width spaces to the SAME character
      count, so the terminator stays where the original had it.

  A translation longer than the source is skipped (never breaks layout).

  Usage:
    .\patch_tray.ps1 -Src <original.exe> -Plan <plan.json> -Out <out.exe>
#>
param(
  [Parameter(Mandatory=$true)][string]$Src,
  [Parameter(Mandatory=$true)][string]$Plan,
  [Parameter(Mandatory=$true)][string]$Out
)
$ErrorActionPreference = 'Stop'

if(-not (Test-Path $Src))  { throw "Source not found: $Src" }
if(-not (Test-Path $Plan)) { throw "Plan not found: $Plan" }

$b       = [System.IO.File]::ReadAllBytes($Src)
$origLen = $b.Length
$enc     = [System.Text.Encoding]::Unicode

# --- locate raw .rsrc section range ---
$pe    = [BitConverter]::ToInt32($b, 0x3c)
$nsec  = [BitConverter]::ToUInt16($b, $pe + 6)
$optsz = [BitConverter]::ToUInt16($b, $pe + 20)
$sec0  = $pe + 24 + $optsz
$rsrcS = -1
$rsrcE = -1
for($i = 0; $i -lt $nsec; $i++){
  $o       = $sec0 + $i * 40
  $secName = [System.Text.Encoding]::ASCII.GetString($b, $o, 8).TrimEnd([char]0)
  $rawSize = [BitConverter]::ToUInt32($b, $o + 16)
  $rawPtr  = [BitConverter]::ToUInt32($b, $o + 20)
  if($secName -eq '.rsrc'){
    $rsrcS = [int]$rawPtr
    $rsrcE = [int]($rawPtr + $rawSize)
  }
}
if($rsrcS -lt 0){ throw '.rsrc section not found' }

function Find-AllHits {
  param([byte[]]$hay, [byte[]]$needle)
  $res  = New-Object System.Collections.Generic.List[int]
  $last = $hay.Length - $needle.Length
  for($i = 0; $i -le $last; $i++){
    $isMatch = $true
    for($k = 0; $k -lt $needle.Length; $k++){
      if($hay[$i + $k] -ne $needle[$k]){ $isMatch = $false; break }
    }
    if(-not $isMatch){ continue }

    # must be followed by a 00 00 terminator
    if(($i + $needle.Length + 1) -ge $hay.Length){ continue }
    if($hay[$i + $needle.Length] -ne 0 -or $hay[$i + $needle.Length + 1] -ne 0){ continue }

    # previous WCHAR must not be printable (avoids hitting inside a longer string)
    if($i -ge 2){
      $pv = [BitConverter]::ToUInt16($hay, $i - 2)
      if($pv -eq 9 -or $pv -eq 10 -or $pv -eq 13 -or ($pv -ge 0x20 -and $pv -le 0x7e)){ continue }
    }
    [void]$res.Add($i)
  }
  return ,$res
}

$jsonText = [System.IO.File]::ReadAllText($Plan, [System.Text.Encoding]::UTF8)
$json     = ConvertFrom-Json -InputObject $jsonText

$pairs = New-Object System.Collections.ArrayList
foreach($item in $json.pairs){
  [void]$pairs.Add([Tuple]::Create([string]$item[0], [string]$item[1]))
}
# "short" holds single-word menu items (ON / OFF / OK); kept separate so they can be
# reviewed with extra care, since a bare two-letter word can occur in many places.
if($null -ne $json.short){
  foreach($item in $json.short.PSObject.Properties){
    [void]$pairs.Add([Tuple]::Create([string]$item.Name, [string]$item.Value))
  }
}

$sites     = 0
$rsrcSites = 0
$miss      = New-Object System.Collections.Generic.List[string]

foreach($pair in $pairs){
  $en = $pair.Item1
  $zh = $pair.Item2
  if($zh.Length -gt $en.Length){
    [void]$miss.Add("LONG: $en")
    continue
  }

  $eb   = $enc.GetBytes($en)
  $hits = Find-AllHits $b $eb
  if($null -eq $hits -or $hits.Count -eq 0){
    [void]$miss.Add("MISS: $en")
    continue
  }

  foreach($j in $hits){
    $inRsrc = ($j -ge $rsrcS -and $j -lt $rsrcE)
    if($inRsrc){
      $z  = $zh.PadRight($en.Length, ' ')
      $zb = $enc.GetBytes($z)
      [Array]::Copy($zb, 0, $b, $j, $zb.Length)
      $rsrcSites++
    } else {
      $zb = $enc.GetBytes($zh)
      [Array]::Copy($zb, 0, $b, $j, $zb.Length)
      for($k = $zb.Length; $k -lt $eb.Length; $k++){ $b[$j + $k] = 0 }
    }
    $sites++
  }
}

$outDir = Split-Path $Out -Parent
if($outDir -and -not (Test-Path $outDir)){ New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
[System.IO.File]::WriteAllBytes($Out, $b)

Write-Host ("  strings replaced : {0} (of which {1} length-padded inside .rsrc)" -f $sites, $rsrcSites)
if($b.Length -ne $origLen){ throw 'Internal error: file length changed' }
if($miss.Count){
  Write-Host ("  NOTE: {0} entry/entries not found (kept in English):" -f $miss.Count) -ForegroundColor Yellow
  $miss | ForEach-Object { Write-Host "    $_" }
}
