; Preserved module choices. Edit, save, then Apply or refresh the combined Network utility.
[Variables]
Columns=1
PanelHeight=236
; Best, an exact adapter alias/description, or a positive interface index.
; Best prefers wired over wireless. Index 0 / aggregate mode is not supported.
NetworkInterface=Best
; bits uses decimal bit/s; bytes uses decimal B/s, KB/s, MB/s.
NetworkUnits=bits
; No longer used by the meter; kept so an older saved file loses nothing.
NetworkInCeilingMbps=100
NetworkOutCeilingMbps=25

; Legacy companion geometry retained for saved-file compatibility; no longer used.
; The combined utility uses Columns and the saved PanelHeight minimum above.
NetworkConnectionColumns=1
NetworkConnectionHeight=236
; This only enables module queries; it never turns the Windows Wi-Fi radio on/off.
NetworkWiFiEnabled=1
; Native WLAN list position, NOT NetworkInterface / Windows IfIndex.
; Use 0 normally. Digits 0..63 only; higher-than-present indexes may fall back to 0.
; Verify the displayed SSID when using multiple Wi-Fi adapters.
NetworkWiFiInterface=0
; Outside lookups, off by default: 1 asks https://ipwho.is/ for the public IP and
; provider, and pings 1.1.1.1. 0 makes no request at all.
NetworkOutsideLookups=0
; Seconds between pings while outside lookups are on: whole number 1 to 3600.
NetworkPingSeconds=30
; 1 makes the Wi-Fi icon follow the signal level; 0 always shows the full icon.
NetworkWiFiLevelIcon=1
; 1 appends each Speedtest CLI result from the meter to Parallax-speedtests.csv in
; Rainmeter's settings folder. 0 writes nothing.
NetworkSpeedLog=0
