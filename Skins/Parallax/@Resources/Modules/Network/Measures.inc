; All interface selectors use the same setting and are reread every second.
[MeasureNetworkAlias]
Measure=SysInfo
Group=ParallaxIdlePause
SysInfoType=ADAPTER_ALIAS
SysInfoData=#NetworkInterface#
UpdateDivider=1
DynamicVariables=1

[MeasureNetworkDescription]
Measure=SysInfo
Group=ParallaxIdlePause
SysInfoType=ADAPTER_DESCRIPTION
SysInfoData=#NetworkInterface#
UpdateDivider=1
DynamicVariables=1

[MeasureNetworkGuid]
Measure=SysInfo
Group=ParallaxIdlePause
SysInfoType=ADAPTER_GUID
SysInfoData=#NetworkInterface#
UpdateDivider=1
DynamicVariables=1

[MeasureNetworkStatus]
Measure=SysInfo
Group=ParallaxIdlePause
SysInfoType=ADAPTER_STATUS
SysInfoData=#NetworkInterface#
UpdateDivider=1
DynamicVariables=1

[MeasureNetworkState]
Measure=SysInfo
Group=ParallaxIdlePause
SysInfoType=ADAPTER_STATE
SysInfoData=#NetworkInterface#
UpdateDivider=1
DynamicVariables=1

[MeasureNetworkIn]
Measure=NetIn
Group=ParallaxIdlePause
Interface=#NetworkInterface#
UseBits=1
Cumulative=0
UpdateDivider=1
DynamicVariables=1

[MeasureNetworkOut]
Measure=NetOut
Group=ParallaxIdlePause
Interface=#NetworkInterface#
UseBits=1
Cumulative=0
UpdateDivider=1
DynamicVariables=1

; Inert until a click on the speed test row: Network.lua sets the command and runs
; it once, hidden.
[MeasureNetworkSpeedRun]
Measure=Plugin
Plugin=RunCommand
State=Hide
OutputType=ANSI
Timeout=120000
FinishAction=[!CommandMeasure MeasureNetworkController "SpeedFinished()"]
UpdateDivider=-1

; Defined after native measures so presentation sees this update's samples.
[MeasureNetworkController]
Measure=Script
Group=ParallaxIdlePause
ScriptFile=#@#Modules\Network\Network.lua
CoreFile=#@#Modules\Network\Core.lua
GraphWidth=#ContentWidth#
GraphHeight=(#NetworkGraphHeight#*#Scale#)
GraphScale=#Scale#
UpdateDivider=1
