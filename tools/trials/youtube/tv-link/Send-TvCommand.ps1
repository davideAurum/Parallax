#requires -Version 5.1
# Sends ONE command to the paired TV, only when you run it. This changes what
# the TV is doing. Keep Watch-Tv.ps1 running in another window to see the
# effect. The command is sent once and never retried.
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)][ValidateSet('pause', 'play', 'next', 'start-playlist')][string]$Command,
    # start-playlist only: a playlist id or an address containing list=.
    [string]$Playlist,
    # start-playlist only, optional: the video of that playlist to start at.
    [ValidatePattern('^[A-Za-z0-9_-]{11}$')][string]$VideoId,
    # Use the cast-session pairing (Pair-Cast.ps1): this changes the cast.
    [switch]$Cast
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'LoungeTrial.psm1') -Force

$name = $Command
$fields = [ordered]@{}
if ($Command -eq 'start-playlist') {
    if (-not $Playlist) { throw 'start-playlist needs -Playlist.' }
    $name = 'setPlaylist'
    $fields['listId'] = Get-PlaylistId $Playlist
    $fields['currentIndex'] = '0'
    $fields['currentTime'] = '0'
    if ($VideoId) { $fields['videoId'] = $VideoId }
} elseif ($Playlist -or $VideoId) {
    throw '-Playlist and -VideoId belong to start-playlist.'
}

$pairing = Read-TvPairing -Cast:$Cast
$log = Get-TrialLogPath -Prefix "command-$Command"
$connected = Connect-LoungeSession $pairing
try {
    foreach ($item in $connected.Events) { Write-TrialLog -Path $log -Record (Get-LoungeEventRecord $item) }
    $result = Send-LoungeCommand $connected.Session $name $fields
    Write-TrialLog -Path $log -Record ([ordered]@{ time = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fff'); name = '(sent)'; command = $name; fields = $fields; status = $result.Status; error = $result.Error })
    Write-Host ("{0}  sent '{1}' to '{2}': HTTP {3} {4}" -f (Get-Date -Format 'HH:mm:ss'), $name, $pairing.Name, $result.Status, $result.Error)
    Write-Host 'HTTP 200 means YouTube accepted it, not that the TV obeyed. Look at the TV.'
} finally {
    $null = Disconnect-LoungeSession $connected.Session
}
