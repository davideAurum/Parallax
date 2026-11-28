# Trial: show the picture-in-picture video over the cover of a running Media skin
# for -Seconds, then exit. Opens a window over the skin; Rainmeter is only looked
# at. Defaults suit the developer copy at 100% scale, 2 columns: the cover is a
# 168 px square 4 px inside the window, with a 10 px corner radius.
param(
    [string]$Skin = 'ParallaxDev\Media\Media.ini',
    [int]$X = 4, [int]$Y = 4, [int]$Size = 168, [int]$Radius = 10,
    [int]$Seconds = 120,
    [switch]$BuildOnly,
    [string]$OutDir = (Join-Path ([IO.Path]::GetTempPath()) 'parallax-video-cover')
)
$ErrorActionPreference = 'Stop'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
New-Item -ItemType Directory -Force $OutDir | Out-Null
$exe = Join-Path $OutDir 'VideoCoverHelper.exe'
$log = & $csc /nologo /platform:x64 "/out:$exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll (Join-Path $PSScriptRoot 'VideoCoverHelper.cs')
if ($LASTEXITCODE) { $log; throw "csc failed ($LASTEXITCODE)" }
if ($BuildOnly) { "built $exe"; return }
& $exe $Skin $X $Y $Size $Radius $Seconds
