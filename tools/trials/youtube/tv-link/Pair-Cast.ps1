#requires -Version 5.1
# Pairs with the YouTube app a cast is ALREADY running on a TV or display:
#   -Address 1.2.3.4   ask that app for its Lounge screen id, get a token
#   -Forget            delete the cast-session pairing
# On the device it only reads: it never launches an app, plays, pauses or
# changes volume. The screen id and token are stored encrypted and never shown.
[CmdletBinding(DefaultParameterSetName = 'Help')]
param(
    [Parameter(ParameterSetName = 'Pair', Mandatory)][string]$Address,
    [Parameter(ParameterSetName = 'Pair')][ValidateRange(1, 65535)][int]$Port = 8009,
    [Parameter(ParameterSetName = 'Forget', Mandatory)][switch]$Forget
)
$ErrorActionPreference = 'Stop'
if ($PSCmdlet.ParameterSetName -eq 'Help') {
    Write-Host 'Nothing sent. Use -Address <ip of the TV or display being cast to>, or -Forget.'
    return
}
Import-Module (Join-Path $PSScriptRoot 'LoungeTrial.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'CastProbe.psm1') -Force

if ($Forget) {
    if (Remove-TvPairing -Cast) { Write-Host 'Cast-session pairing deleted from this PC.' }
    else { Write-Host 'No cast-session pairing was stored.' }
    return
}

$answer = Get-CastScreenId -Address $Address -Port $Port
if ($answer.State -eq 'no-status') { Write-Host 'The device did not report its status. Nothing was asked or stored.'; return }
if ($answer.State -eq 'not-running') {
    $running = if ($answer.Running) { $answer.Running } else { 'nothing' }
    Write-Host "YouTube is not running on that device (running: $running). Nothing was asked or stored. Start the cast and try again."
    return
}
if ($answer.State -ne 'ok') {
    $fields = if ($answer.Fields.Count) { $answer.Fields -join ', ' } else { 'no reply' }
    Write-Host "The YouTube app gave no screen id (reply fields: $fields). Nothing was stored."
    return
}
Register-TrialSecret $answer.ScreenId
$token = Get-LoungeToken $answer.ScreenId
Save-TvPairing (New-CastPairing -ScreenId $answer.ScreenId -LoungeToken $token -Name "YouTube cast at $Address")
Write-Host "Paired with the YouTube cast at $Address."
Write-Host ('Fields the app answered with: {0}' -f ($answer.Fields -join ', '))
try {
    $same = if ((Read-TvPairing).ScreenId -ceq $answer.ScreenId) { 'yes' } else { 'no' }
} catch { $same = 'unknown (no TV-code pairing stored)' }
Write-Host "Same screen as the TV-code pairing: $same"
Write-Host ('Stored, encrypted for your Windows account, in {0}' -f (Join-Path (Get-TrialRoot) 'cast-pairing.json'))
Write-Host 'Next: Watch-Tv.ps1 -Cast'
