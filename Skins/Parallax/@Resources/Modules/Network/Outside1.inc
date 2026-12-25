; Network outside lookups On (NetworkOutsideLookups=1): public IP and provider
; from ipwho.is, and a ping to 1.1.1.1. Nothing is written to disk.

; Inert until Outside.lua asks: on load, when the adapter, gateway or SSID
; changes and when internet status returns. Never on a timer (UpdateDivider=-1).
; Flags keep the answer and any cookie off the disk (Windows' internet cache).
[MeasureNetworkPublicIP]
Measure=WebParser
URL=https://ipwho.is/
RegExp=(?s)^(.{1,8193})
StringIndex=1
Codepage=65001
Flags=ForceReload|NoCacheWrite|NoCookies
LogSubstringErrors=0
Disabled=1
UpdateDivider=-1
FinishAction=[!UpdateMeasure MeasureNetworkPublicIP][!CommandMeasure MeasureNetworkOutside "PublicReady()"]
OnConnectErrorAction=[!CommandMeasure MeasureNetworkOutside "PublicFailed()"]
OnRegExpErrorAction=[!CommandMeasure MeasureNetworkOutside "PublicFailed()"]

; A numeric address, so a ping makes no DNS query. UpdateRate counts this
; one-second skin's updates; Outside.lua sets it from NetworkPingSeconds.
[MeasureNetworkPing]
Measure=Plugin
Plugin=PingPlugin
DestAddress=1.1.1.1
UpdateRate=30
Timeout=3000
TimeoutValue=-1
Group=ParallaxIdlePause
UpdateDivider=1
; Runs on a reply or a timeout; until then the row reads "--".
FinishAction=[!CommandMeasure MeasureNetworkOutside "PingDone()"]

[MeasureNetworkOutside]
Measure=Script
ScriptFile=#@#Modules\Network\Outside.lua
CoreFile=#@#Modules\Network\Core.lua
Group=ParallaxIdlePause
UpdateDivider=1
