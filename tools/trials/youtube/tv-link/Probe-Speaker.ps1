#requires -Version 5.1
# Read-only look at Google Cast speakers and displays on this network.
#   -Discover          list Cast devices (mDNS)
#   -Name "Kitchen"    discover, then read that device's status
#   -Address 1.2.3.4   read that device's status without discovery
# Sends GET_STATUS only; never plays, pauses, launches or changes volume.
[CmdletBinding(DefaultParameterSetName = 'Help')]
param(
    [Parameter(ParameterSetName = 'Discover', Mandatory)][switch]$Discover,
    [Parameter(ParameterSetName = 'Name', Mandatory)][string]$Name,
    [Parameter(ParameterSetName = 'Address', Mandatory)][string]$Address,
    [ValidateRange(1, 65535)][int]$Port = 8009
)
$ErrorActionPreference = 'Stop'
if ($PSCmdlet.ParameterSetName -eq 'Help') {
    Write-Host 'Nothing sent. Use -Discover, -Name "<device name>" or -Address <ip>.'
    return
}
Import-Module (Join-Path $PSScriptRoot 'LoungeTrial.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'CastProbe.psm1') -Force
$log = Get-TrialLogPath -Prefix 'speaker'
$target = $Address

if (-not $target) {
    $devices = @(Find-CastDevices)
    foreach ($device in $devices) { Write-TrialLog -Path $log -Record ([ordered]@{ kind = 'device'; device = $device }) }
    if (-not $devices.Count) { Write-Host 'No Cast device answered. Same network? Windows Firewall may block the replies.'; return }
    $devices | Format-Table Name, Model, Address, Port, Status -AutoSize | Out-Host
    if ($Discover) { Write-Host "Log: $log"; return }
    $match = @($devices | Where-Object { $_.Name -eq $Name })
    if ($match.Count -ne 1 -or -not $match[0].Address) { throw "No single device called '$Name' with an address." }
    $target = $match[0].Address
    $Port = $match[0].Port
}

$status = Get-CastStatus -Address $target -Port $Port
$record = [ordered]@{
    time       = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss')
    kind       = 'status'
    receiver   = Protect-TrialValue $status.Receiver
    media      = Protect-TrialValue $status.Media
    mediaError = $status.MediaError
}
Write-TrialLog -Path $log -Record $record
Write-Host 'Receiver status:'
Write-Host (ConvertTo-Json -InputObject $record.receiver -Depth 20)
Write-Host 'Media status:'
if ($status.Media) { Write-Host (ConvertTo-Json -InputObject $record.media -Depth 20) }
else { Write-Host "  none. $($status.MediaError)" }
Write-Host "Log: $log"
