#requires -Version 5.1
# Pairs this PC with a TV using the code from the TV's YouTube app
# (Settings > Link with TV code). Contacts youtube.com only; changes nothing
# the TV is playing. -Show prints the stored pairing; -Forget deletes it.
[CmdletBinding(DefaultParameterSetName = 'Pair')]
param(
    [Parameter(ParameterSetName = 'Pair')][string]$Code,
    [Parameter(ParameterSetName = 'Show', Mandatory)][switch]$Show,
    [Parameter(ParameterSetName = 'Forget', Mandatory)][switch]$Forget
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'LoungeTrial.psm1') -Force

if ($Forget) {
    if (Remove-TvPairing) { Write-Host 'Pairing deleted from this PC. To remove it on the TV too, use Unlink all devices there.' }
    else { Write-Host 'No pairing was stored.' }
    return
}
if ($Show) {
    $pairing = Read-TvPairing
    Write-Host ("Paired TV: '{0}', paired {1}" -f $pairing.Name, $pairing.PairedAt)
    return
}
if (-not $Code) { $Code = Read-Host 'TV code (YouTube on the TV: Settings > Link with TV code)' }
$digits = $Code -replace '[\s-]', ''
if ($digits -notmatch '^\d{6,20}$') { throw 'The TV code should be digits only (spaces and dashes are fine).' }
$pairing = Request-TvPairing $digits
Register-TrialSecret $pairing.ScreenId
Register-TrialSecret $pairing.LoungeToken
Save-TvPairing $pairing
Write-Host ("Paired with '{0}'." -f $pairing.Name)
Write-Host ('Fields the pairing answer carried: {0}' -f ($pairing.Fields -join ', '))
Write-Host ('Stored, encrypted for your Windows account, in {0}' -f (Join-Path (Get-TrialRoot) 'pairing.json'))
Write-Host 'Next: Watch-Tv.ps1'
