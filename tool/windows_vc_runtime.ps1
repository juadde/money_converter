# Copies the Visual C++ runtime next to the Windows app, and checks that
# every runtime DLL the exe and the DLLs import is there.
#
# Flutter apps need it, and it is not installed on every PC
# ("VCRUNTIME140_1.dll was not found"). The files are the redistributable
# ones of the runner's Visual Studio (app-local deployment).
#
# Usage: pwsh tool/windows_vc_runtime.ps1 build/windows/x64/runner/Release
param([Parameter(Mandatory)] [string] $Release)
$ErrorActionPreference = 'Stop'

$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * `
  -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$crt = Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC14*.CRT" -Directory |
  Sort-Object { [version]$_.Parent.Parent.Name } | Select-Object -Last 1
if (-not $crt) { throw "Visual C++ redistributable files not found under $vs" }
Write-Output "Runtime from $($crt.FullName)"
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  Copy-Item (Join-Path $crt.FullName $dll) $Release
}

$dumpbin = Get-ChildItem "$vs\VC\Tools\MSVC\*\bin\Hostx64\x64\dumpbin.exe" | Select-Object -Last 1
$missing = @()
foreach ($bin in Get-ChildItem "$Release\*" -Include *.exe, *.dll) {
  $deps = & $dumpbin.FullName /nologo /dependents $bin.FullName |
    Select-String '^\s+(\S+\.dll)\s*$' | ForEach-Object { $_.Matches[0].Groups[1].Value }
  foreach ($dep in $deps) {
    if ($dep -match '^(msvcp|vcruntime|concrt|vccorlib)' -and -not (Test-Path (Join-Path $Release $dep))) {
      $missing += "$($bin.Name) -> $dep"
    }
  }
}
if ($missing) { throw "Visual C++ runtime DLLs missing: $($missing -join ', ')" }
Get-ChildItem $Release -Filter *.dll | Format-Table Name, Length
