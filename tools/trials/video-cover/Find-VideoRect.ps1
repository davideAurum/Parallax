# Trial: can Windows accessibility (UI Automation) say where the YouTube video is
# in a Chrome window? Windows PowerShell 5.1. Opens nothing and changes no page.
# Asking switches Chrome's accessibility support on until Chrome restarts.
# Prints only positions, sizes, element classes and timings: no titles, text or
# addresses.
param([int]$Rounds = 3)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, WindowsBase
Add-Type 'using System; using System.Runtime.InteropServices; public static class Dpi { [DllImport("user32")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c); [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Rt,B; } [DllImport("user32")] public static extern bool GetWindowRect(IntPtr h, out R r); }'
[void][Dpi]::SetThreadDpiAwarenessContext([IntPtr]::new(-4))
$chrome = Get-Process chrome -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like '*YouTube*' } | Select-Object -First 1
if (-not $chrome) { 'No Chrome window with a YouTube tab in front.'; return }
$handle = $chrome.MainWindowHandle
$w = New-Object Dpi+R; [void][Dpi]::GetWindowRect($handle, [ref]$w)
"window at $($w.L),$($w.T) size $($w.Rt - $w.L)x$($w.B - $w.T)"
$window = [Windows.Automation.AutomationElement]::FromHandle($handle)

# Walks the page once, keeping only elements whose class names the player uses.
function Find-Player {
    $walker = [Windows.Automation.TreeWalker]::RawViewWalker
    $queue = New-Object Collections.Generic.Queue[object]
    $queue.Enqueue($window)
    $seen = 0; $hits = @()
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($queue.Count -and $seen -lt 6000 -and $clock.Elapsed.TotalSeconds -lt 20) {
        $element = $queue.Dequeue(); $seen++
        try { $info = $element.Current } catch { continue }
        $class = [string]$info.ClassName
        if ($class -match 'html5-main-video|html5-video-container|html5-video-player' -or [string]$info.Name -eq 'YouTube Video Player') {
            $r = $info.BoundingRectangle
            $short = ($class -split ' ' | Where-Object { $_ -match '^(html5|video-|ytp-(fullscreen|small|large|autohide))' }) -join ' '
            $hits += [pscustomobject]@{ Element = $element; Class = $short; Type = $info.ControlType.ProgrammaticName; Rect = $r; Offscreen = $info.IsOffscreen }
        }
        try {
            $child = $walker.GetFirstChild($element)
            while ($child) { $queue.Enqueue($child); $child = $walker.GetNextSibling($child) }
        } catch { }
    }
    [pscustomobject]@{ Hits = $hits; Seen = $seen; Milliseconds = $clock.ElapsedMilliseconds }
}

$best = $null
for ($round = 1; $round -le $Rounds; $round++) {
    $found = Find-Player
    "round ${round}: looked at $($found.Seen) elements in $($found.Milliseconds) ms, $($found.Hits.Count) player element(s)"
    foreach ($hit in $found.Hits) {
        $r = $hit.Rect
        $shape = if ($r.Height -gt 0) { '{0:0.00}' -f ($r.Width / $r.Height) } else { '-' }
        "  $($hit.Type -replace 'ControlType.','') [$($hit.Class)] at $([int]$r.X),$([int]$r.Y) size $([int]$r.Width)x$([int]$r.Height) shape $shape offscreen=$($hit.Offscreen)"
    }
    if ($found.Hits.Count) { $best = $found.Hits[0]; break }
    Start-Sleep -Seconds 3
}
# Reading one remembered element again is what following the video would cost.
if ($best) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    for ($i = 0; $i -lt 20; $i++) { $r = $best.Element.Current.BoundingRectangle }
    'reading that element again: {0:0.0} ms each' -f ($clock.Elapsed.TotalMilliseconds / 20)
}
