# Lifecycle checks for VideoCoverProvider.ps1. Windows PowerShell 5.1. Opens no
# visible window: the stand-in skin window is created but never shown, so the
# worker never draws, even with picture-in-picture open. Rainmeter is not touched.
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms

$provider = Join-Path (Split-Path -Parent $PSScriptRoot) 'VideoCoverProvider.ps1'
$host51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$ini = Join-Path ([IO.Path]::GetTempPath()) ('PxVideoCover-' + [guid]::NewGuid().ToString('N') + '\Media.ini')
$script:checks = 0; $script:failures = 0
$started = New-Object Collections.Generic.List[Diagnostics.Process]

function Assert-True { param([bool]$Value, [string]$What) $script:checks++; if (-not $Value) { $script:failures++; Write-Host "FAIL $What" } }

function Start-Worker {
    param([string]$Lease = '')
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $host51
    $info.Arguments = '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "{0}" -Command Run -SkinIni "{1}" -SkinClass ""' -f $provider, $ini
    if ($Lease) { $info.Arguments += ' -OwnerLease ' + $Lease }
    $info.UseShellExecute = $false; $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $process = [Diagnostics.Process]::Start($info)
    $started.Add($process)
    $process
}

# Keeps the stand-in window answering while waiting: the worker reads its title.
function Wait-Pumping {
    param([int]$Milliseconds, [Diagnostics.Process]$Until)
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.ElapsedMilliseconds -lt $Milliseconds) {
        [Windows.Forms.Application]::DoEvents()
        if ($Until -and $Until.HasExited) { return $true }
        Start-Sleep -Milliseconds 20
    }
    return $false
}

function Get-Ending {
    param([Diagnostics.Process]$Process, [int]$Within = 15000)
    if (-not (Wait-Pumping $Within $Process)) { return 'still running' }
    $err = $Process.StandardError.ReadToEnd()
    if ($err) { Write-Host $err }
    $Process.StandardOutput.ReadToEnd().Trim()
}

function Invoke-Stop { (& $host51 -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $provider -Command Stop -SkinIni $ini) -join "`n" }

# The place format Media writes, read by the worker's own parser.
$source = [IO.File]::ReadAllText((Join-Path (Split-Path -Parent $PSScriptRoot) 'VideoCoverWindow.cs.txt'))
Add-Type -TypeDefinition $source -ReferencedAssemblies System.Windows.Forms, System.Drawing
function Read-Place { param([string]$Value) [Parallax.VideoCover.Place]::Parse($Value) }
$place = Read-Place '1|4|4|168|10|20,30,40,255|0'
Assert-True ($place -and $place.X -eq 4 -and $place.Y -eq 4 -and $place.Size -eq 168 -and $place.Radius -eq 10) 'Parses a place'
Assert-True ($place.Fill.R -eq 20 -and $place.Fill.B -eq 40 -and $place.Fill.A -eq 255) 'Reads a decimal color as opaque'
Assert-True ((Read-Place '1|4|4|168|10|1A2B3C80|0').Fill.G -eq 0x2B) 'Reads a hex color'
Assert-True ((Read-Place '1|4|4|168|10|nonsense|0').Fill.R -eq 16) 'An unreadable color is dark gray'
Assert-True (-not $place.Zoom -and (Read-Place '1|4|4|168|10|0,0,0|1').Zoom) 'Reads the zoom choice'
foreach ($bad in '0|0|0|0|0|0,0,0|0', '0|4|4|168|10|0,0,0|0', '', '1|4|4|36|10|0,0,0|0', '1|-4|4|168|10|0,0,0|0', '1|4|4|168|90|0,0,0|0', '1|4|4|168|10|0,0,0', '1|4|4|9999|10|0,0,0|0', '1|4.5|4|168|10|0,0,0|0', '1|4|4|168|10|0,0,0|2') {
    Assert-True ($null -eq (Read-Place $bad)) "No place from '$bad'"
}
$shipped = @(Get-Content -LiteralPath (Join-Path (Split-Path -Parent $PSScriptRoot) 'VideoCoverState.inc') | Where-Object { $_ -like 'VideoCoverState=*' })
Assert-True ($shipped.Count -eq 1 -and $null -eq (Read-Place $shipped[0].Substring(16))) 'The shipped state covers nothing'

$form = $null
function New-StandIn {
    $window = New-Object Windows.Forms.Form
    $window.Text = $ini
    $null = $window.Handle   # create it without showing it
    $window
}

try {
    Assert-True ((Invoke-Stop) -eq 'not-running') 'Stop with no worker'
    Assert-True ((Get-Ending (Start-Worker)) -eq 'skin-gone') 'No skin window: the worker gives up'

    $form = New-StandIn
    $worker = Start-Worker
    Assert-True (-not (Wait-Pumping 9000 $worker)) 'Stays while the skin window exists'
    $worker.Refresh()
    $cpuBefore = $worker.TotalProcessorTime
    $null = Wait-Pumping 10000 $worker
    $worker.Refresh()
    $cpu = ($worker.TotalProcessorTime - $cpuBefore).TotalMilliseconds / 100
    Write-Host ('Idle worker: {0:0.00}% of one core, working set {1:0} MB, private {2:0} MB' -f $cpu, ($worker.WorkingSet64 / 1MB), ($worker.PrivateMemorySize64 / 1MB))
    Assert-True ((Get-Ending (Start-Worker)) -eq 'already-running') 'A second worker for the same config refuses'
    $stopping = Start-Process $host51 -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "{0}" -Command Stop -SkinIni "{1}" -Quiet' -f $provider, $ini) -WindowStyle Hidden -PassThru
    $null = $stopping.Handle; $started.Add($stopping)
    Assert-True ((Get-Ending $worker) -eq 'stopped') 'Stop ends the worker'
    $null = Wait-Pumping 15000 $stopping
    Assert-True ($stopping.HasExited -and $stopping.ExitCode -eq 0) 'Stop reports success'

    # A stand-in for Rainmeter: the worker must leave when its owner does.
    $ownerProcess = Start-Process $host51 -ArgumentList '-NoProfile -Command Start-Sleep -Seconds 120' -WindowStyle Hidden -PassThru
    $started.Add($ownerProcess)
    $lease = '{0}:{1}' -f $ownerProcess.Id, $ownerProcess.StartTime.ToUniversalTime().Ticks
    $worker = Start-Worker $lease
    Assert-True (-not (Wait-Pumping 6000 $worker)) 'Stays while its owner runs'
    $ownerProcess.Kill()
    Assert-True ((Get-Ending $worker) -eq 'owner') 'Leaves when its owner exits'
    Assert-True ((Get-Ending (Start-Worker $lease)) -eq 'owner') 'Does not start for an owner that is gone'

    $worker = Start-Worker
    $null = Wait-Pumping 6000 $worker
    $form.Dispose(); $form = $null
    Assert-True ((Get-Ending $worker) -eq 'skin-gone') 'Leaves when the skin window goes'
} finally {
    if ($form) { $form.Dispose() }
    foreach ($process in $started) { if (-not $process.HasExited) { $script:failures++; Write-Host "FAIL left running: $($process.Id)"; $process.Kill() } }
}
"$($script:checks) checks, $($script:failures) failures"
if ($script:failures) { exit 1 }
