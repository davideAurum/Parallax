# Builds VideoCoverTrial.cs with the csc.exe that ships with Windows and runs it.
# Every mode opens windows on screen; -BuildOnly opens nothing. Nothing is
# installed and Rainmeter is not touched.
#   .\Run-Trial.ps1 -Mode synthetic          our own test picture only
#   .\Run-Trial.ps1 -Mode browser            with a YouTube video playing
#   .\Run-Trial.ps1 -Mode cover              covers that screen for 30 s
#   .\Run-Trial.ps1 -Mode pip                with picture-in-picture open
param(
    [ValidateSet('synthetic', 'browser', 'pip', 'cover')][string]$Mode = 'synthetic',
    [string]$Crop,
    [switch]$BuildOnly,
    [string]$OutDir = (Join-Path ([IO.Path]::GetTempPath()) 'parallax-video-cover')
)
$ErrorActionPreference = 'Stop'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
New-Item -ItemType Directory -Force $OutDir | Out-Null
$exe = Join-Path $OutDir 'VideoCoverTrial.exe'
$log = & $csc /nologo /platform:x64 "/out:$exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll (Join-Path $PSScriptRoot 'VideoCoverTrial.cs')
if ($LASTEXITCODE) { $log; throw "csc failed ($LASTEXITCODE)" }
if ($BuildOnly) { "built $exe"; return }
if ($Crop) { & $exe $Mode $Crop } else { & $exe $Mode }
