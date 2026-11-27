#requires -Version 5.1
# Watches the paired TV and logs every event it sends (redacted). The one
# request it adds is getNowPlaying, which asks and changes nothing. It never
# sends play, pause, next or a playlist. Stop with Ctrl+C.
[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9-]+$')][string]$Label = 'watch',
    [ValidateRange(1, 240)][int]$Minutes = 30,
    # Also look up each video id's title on youtube.com (public oEmbed).
    [switch]$Titles
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'LoungeTrial.psm1') -Force

$pairing = Read-TvPairing
$log = Get-TrialLogPath -Prefix "tv-$Label"
$seen = [ordered]@{}
$titleCache = @{}
$flags = @{ Disconnected = $false }

$onEvent = {
    param($item)
    $record = Get-LoungeEventRecord $item
    Write-TrialLog -Path $log -Record $record
    if (-not $seen.Contains($item.Name)) { $seen[$item.Name] = New-Object 'System.Collections.Generic.List[string]' }
    foreach ($entry in $record.data) {
        if ($entry -is [Collections.IDictionary]) {
            foreach ($key in @($entry.Keys)) { if (-not $seen[$item.Name].Contains($key)) { $seen[$item.Name].Add($key) } }
        }
    }
    if ($item.Name -eq 'loungeScreenDisconnected') { $flags.Disconnected = $true }
    if ($item.Name -cnotin 'noop', 'c', 'S') { Write-Host (Format-LoungeEvent $record) }
    if ($Titles) {
        foreach ($entry in $record.data) {
            if ($entry -is [Collections.IDictionary] -and $entry.Contains('videoId') -and $entry['videoId']) {
                $video = [string]$entry['videoId']
                if (-not $titleCache.ContainsKey($video)) {
                    $titleCache[$video] = Get-VideoTitle $video
                    $title = if ($titleCache[$video]) { $titleCache[$video] } else { '(title unavailable)' }
                    Write-Host "          title of ${video}: $title"
                    Write-TrialLog -Path $log -Record ([ordered]@{ time = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fff'); name = '(oembed)'; videoId = $video; title = $titleCache[$video] })
                }
            }
        }
    }
}

$deadline = (Get-Date).AddMinutes($Minutes)
$session = $null
$failures = 0
Write-Host ("Watching '{0}' for up to {1} minutes. Ctrl+C stops." -f $pairing.Name, $Minutes)
Write-Host "Log: $log"
try {
    while ((Get-Date) -lt $deadline) {
        if ($null -eq $session) {
            try {
                $connected = Connect-LoungeSession $pairing
                $session = $connected.Session
                Write-Host ('{0}  (connected)' -f (Get-Date -Format 'HH:mm:ss'))
                foreach ($item in $connected.Events) { & $onEvent $item }
                $asked = Send-LoungeCommand $session 'getNowPlaying'
                if ($asked.Status -ne 200) { Write-Host "(getNowPlaying answered HTTP $($asked.Status))" }
            } catch {
                $failures++
                Write-Host (Hide-TrialSecret $_.Exception.Message)
                if ($failures -ge 6) { throw 'Gave up after 6 failed attempts in a row.' }
                Start-Sleep -Seconds ([Math]::Min(30, 3 * $failures))
                continue
            }
        }
        $started = Get-Date
        $result = Read-LoungeStream -Session $session -OnEvent $onEvent -Deadline $deadline
        if ($flags.Disconnected) {
            $flags.Disconnected = $false
            Write-Host '(the TV screen disconnected; reconnecting in 10 s)'
            $session = $null
            Start-Sleep -Seconds 10
        } elseif ($result.Status -ne 200 -or $result.Error) {
            $failures++
            Write-Host "(connection ended: HTTP $($result.Status) $($result.Error))"
            if ($failures -ge 6) { throw 'Gave up after 6 failed attempts in a row.' }
            if ($result.Status -in 400, 401, 404, 410) { $session = $null }
            Start-Sleep -Seconds ([Math]::Min(30, 3 * $failures))
        } else {
            $failures = 0
            # An answer that ends at once must not become a tight loop.
            if (((Get-Date) - $started).TotalSeconds -lt 2) { Start-Sleep -Seconds 2 }
        }
    }
} finally {
    if ($null -ne $session) { $null = Disconnect-LoungeSession $session }
    Write-Host ''
    Write-Host 'Event names seen, with their field names:'
    foreach ($name in @($seen.Keys)) {
        Write-Host ('  {0}: {1}' -f $name, ($seen[$name] -join ', '))
    }
    Write-Host "Log: $log"
}
