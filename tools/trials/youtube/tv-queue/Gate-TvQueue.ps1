#requires -Version 5.1
# Live gate for the TV queue worker (goal youtube-playback, stage 2, M2).
# Developer-only; not shipped. Drives the real worker in
# Skins\Parallax\@Resources\Modules\Media\TvQueue with its normal data folder
# (%LOCALAPPDATA%\Parallax\Media\YouTube) and prints only states, counts and the
# worker's diagnostics lines (event and field names, numbers, HTTP statuses):
# no video ids, titles, tokens or addresses.
#
#   .\Gate-TvQueue.ps1 pair [-Code n]  pair by the TV code; starts the worker with diagnostics
#   .\Gate-TvQueue.ps1 start           start again (diagnostics on)
#   .\Gate-TvQueue.ps1 status          snapshot state and the last diagnostics lines
#   .\Gate-TvQueue.ps1 pause|play|next send one command, then show what arrived
#   .\Gate-TvQueue.ps1 jump -Row 3     jump to row 3 of the up next now shown
#   .\Gate-TvQueue.ps1 events          the last diagnostics lines
#   .\Gate-TvQueue.ps1 stop | forget
# Each command changes what the TV does and is sent once, never resent.
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)][ValidateSet('pair', 'start', 'status', 'pause', 'play', 'next', 'jump', 'refresh', 'events', 'stop', 'forget')][string]$Step,
    # pair: the TV code (asked for when left out).
    [string]$Code = '',
    [ValidateRange(1, 20)][int]$Row = 1,
    [ValidateRange(1, 60)][int]$WaitSeconds = 6,
    [ValidateRange(1, 200)][int]$Tail = 25
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
$provider = Join-Path $repo 'Skins\Parallax\@Resources\Modules\Media\TvQueue\TvProvider.ps1'
$hostPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$data = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Parallax\Media\YouTube'
$log = Join-Path $data 'events.log'

function Invoke-Provider { param([string[]]$Arguments); & $hostPath -NoProfile -ExecutionPolicy Bypass -File $provider @Arguments }
function Get-LogLines { if (Test-Path -LiteralPath $log) { return @(Get-Content -LiteralPath $log) } else { return @() } }
function Show-Since { param([int]$From)
    $lines = Get-LogLines
    if ($lines.Count -gt $From) { $lines[$From..($lines.Count - 1)] | ForEach-Object { '  ' + $_ } } else { '  (no new diagnostics lines)' }
}
function Get-Observed {
    $snapshot = Join-Path $data 'tv.snapshot'
    if (-not (Test-Path -LiteralPath $snapshot)) { throw 'No snapshot yet.' }
    $line = @(Get-Content -LiteralPath $snapshot | Where-Object { $_ -like 'observed=*' })[0]
    return [long]$line.Substring(9)
}

switch ($Step) {
    'pair' { $pairArgs = @('-Command', 'Pair', '-Diagnostics'); if ($Code) { $pairArgs += @('-Code', $Code) }; Invoke-Provider $pairArgs; Start-Sleep -Seconds $WaitSeconds; Invoke-Provider @('-Command', 'Status'); Show-Since 0 }
    'start' { $from = (Get-LogLines).Count; Invoke-Provider @('-Command', 'Start', '-Diagnostics'); Start-Sleep -Seconds $WaitSeconds; Invoke-Provider @('-Command', 'Status'); Show-Since $from }
    'status' { Invoke-Provider @('-Command', 'Status'); $lines = Get-LogLines; $lines | Select-Object -Last $Tail | ForEach-Object { '  ' + $_ } }
    'events' { Get-LogLines | Select-Object -Last $Tail }
    { $_ -in @('pause', 'play', 'next', 'refresh') } {
        $from = (Get-LogLines).Count
        Invoke-Provider @('-Command', 'Send', '-Action', $Step)
        Start-Sleep -Seconds $WaitSeconds
        Invoke-Provider @('-Command', 'Status')
        Show-Since $from
    }
    'jump' {
        $from = (Get-LogLines).Count
        $observed = Get-Observed
        Invoke-Provider @('-Command', 'Send', '-Action', 'jump', '-Row', $Row, '-Observed', $observed)
        Start-Sleep -Seconds $WaitSeconds
        Invoke-Provider @('-Command', 'Status')
        Show-Since $from
    }
    'stop' { Invoke-Provider @('-Command', 'Stop') }
    'forget' { Invoke-Provider @('-Command', 'Forget') }
}
