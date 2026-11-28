# Original Parallax video cover worker. Windows PowerShell 5.1.
# Shows the browser's picture-in-picture window over one Media config's cover.
# No network, no storage, no playback control; Rainmeter is only looked at.
# Stage 1 (docs/handoffs/video-cover-plan.md): nothing in the skin starts it yet,
# and the cover's place is passed in by hand.
[CmdletBinding()]
param(
    [ValidateSet('Help','Run','Stop')][string]$Command = 'Help',
    # The full path of the config's ini, which is the skin window's title.
    [string]$SkinIni,
    [int]$X = -1, [int]$Y = -1, [int]$Size = 0, [int]$Radius = 0,
    [string]$OwnerLease = '',
    # Tests only: a stand-in window has another class; empty accepts any.
    [AllowEmptyString()][string]$SkinClass = 'RainmeterMeterWindow',
    [switch]$Quiet
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function Write-VideoCoverResult {
    param([string]$Text, [int]$Code)
    if (-not $Quiet) { Write-Output $Text }
    exit $Code
}

# One worker per config: the names are shared by every Run and Stop for it.
function Get-VideoCoverName {
    param([string]$Ini)
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $hash = [Security.Cryptography.SHA256]::Create()
    try { $hex = [BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::UTF8.GetBytes($sid + '|' + $Ini.ToLowerInvariant()))).Replace('-','') }
    finally { $hash.Dispose() }
    'Local\Parallax.Media.VideoCover.' + $hex
}

if ($Command -eq 'Help') {
    'VideoCoverProvider.ps1 -Command Run -SkinIni <Media.ini> -X <n> -Y <n> -Size <n> -Radius <n> [-OwnerLease <pid:ticks>]'
    'VideoCoverProvider.ps1 -Command Stop -SkinIni <Media.ini>'
    exit 0
}
if ([string]::IsNullOrEmpty($SkinIni) -or -not [IO.Path]::IsPathRooted($SkinIni)) { Write-VideoCoverResult 'A full -SkinIni path is required.' 2 }
$name = Get-VideoCoverName $SkinIni

if ($Command -eq 'Stop') {
    $event = $null
    try { $event = [Threading.EventWaitHandle]::OpenExisting($name + '.Stop') }
    catch [Threading.WaitHandleCannotBeOpenedException] { Write-VideoCoverResult 'not-running' 0 }
    try { $null = $event.Set() } finally { $event.Dispose() }
    $mutex = New-Object Threading.Mutex($false, $name)
    try {
        try { $free = $mutex.WaitOne(10000) } catch [Threading.AbandonedMutexException] { $free = $true }
        if (-not $free) { Write-VideoCoverResult 'still-running' 1 }
        $mutex.ReleaseMutex()
    } finally { $mutex.Dispose() }
    Write-VideoCoverResult 'stopped' 0
}

if ($X -lt 0 -or $Y -lt 0 -or $Size -lt 64 -or $Size -gt 2048 -or $Radius -lt 1 -or $Radius * 2 -gt $Size) {
    Write-VideoCoverResult 'Cover placement is missing or out of range.' 2
}
Import-Module (Join-Path (Split-Path -Parent $PSScriptRoot) 'ProviderOwner.psm1') -DisableNameChecking
$owner = Open-MediaOwner $OwnerLease
if ($owner -is [bool]) { Write-VideoCoverResult 'owner' 0 }

$mutex = New-Object Threading.Mutex($false, $name)
$held = $false; $stop = $null
try {
    try { $held = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $held = $true }
    if (-not $held) { Write-VideoCoverResult 'already-running' 0 }
    # Made before the compile below, so a Stop during start-up is not lost.
    $stop = New-Object Threading.EventWaitHandle($false, [Threading.EventResetMode]::ManualReset, ($name + '.Stop'))
    $null = $stop.Reset()
    $source = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'VideoCoverWindow.cs.txt'))
    Add-Type -TypeDefinition $source -ReferencedAssemblies System.Windows.Forms, System.Drawing
    $reason = [Parallax.VideoCover.Host]::Run($SkinIni, $SkinClass, $X, $Y, $Size, $Radius, $stop, $owner)
    Write-VideoCoverResult $reason 0
} finally {
    if ($null -ne $stop) { $stop.Dispose() }
    if ($held) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
    if ($owner) { $owner.Dispose() }
}
