; Independent Network settings: aligned labels and compact value fields.
[StyleNetworkSettingsUI]
Group=NetworkSettingsUI

[MeterNetworkSettingsTitle]
Meter=String
MeterStyle=StyleTitle | StyleTitleRow | StyleNetworkSettingsUI
X=#ContentX#
W=(#ContentWidth#-28*#Scale#)
Text=Network Settings

[MeterNetworkSettingsClose]
Meter=String
MeterStyle=StyleButton | StyleNetworkSettingsUI
X=(#ContentX#+#ContentWidth#)
Y=#TitleRowCenterY#
W=(18*#Scale#)
H=(18*#Scale#)
StringAlign=RightCenter
Padding=0,0,0,0
Text=X
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "Close()"]

[MeterNetworkSettingsAdapterRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+101*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "OpenFile()"]

[MeterNetworkSettingsAdapterLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+103*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Adapter selector
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "OpenFile()"]

[MeterNetworkSettingsAdapterValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsValue | StyleNetworkSettingsUI
Y=(#Inset#+101*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-156*#Scale#)
H=(18*#Scale#)
Padding=(3*#Scale#),#Scale#,(3*#Scale#),#Scale#
StringAlign=Left
SolidColor=0,0,0,0
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "OpenFile()"]

[MeterNetworkSettingsUnitsRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+129*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
; Backing is passive. Labels and separated controls declare their own hit targets.

[MeterNetworkSettingsUnitsLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+131*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Traffic units
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleUnits()"]

[MeterNetworkSettingsUnitsDecrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+159*#Scale#)
Y=(#Inset#+130*#Scale#)
Text=<
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "CycleUnits(-1)"]

[MeterNetworkSettingsUnitsFrame]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperFrame | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#)
Y=(#Inset#+129*#Scale#)
W=(#ContentWidth#-194*#Scale#)
H=(20*#Scale#)
Shape=Rectangle (#Scale#/2),(#Scale#/2),(#ContentWidth#-195*#Scale#),(19*#Scale#),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth #Scale#
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleUnits()"]

[MeterNetworkSettingsUnitsValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperValue | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#+(#ContentWidth#-194*#Scale#)/2)
Y=(#Inset#+130*#Scale#)
W=(#ContentWidth#-200*#Scale#)
H=(18*#Scale#)
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleUnits()"]

[MeterNetworkSettingsUnitsIncrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+#ContentWidth#-9*#Scale#)
Y=(#Inset#+130*#Scale#)
Text=>
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "CycleUnits(1)"]

[MeterNetworkSettingsWidthRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+157*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
; Backing is passive. Labels and separated controls declare their own hit targets.

[MeterNetworkSettingsWidthLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+159*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Network columns
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('Columns')"]

[MeterNetworkSettingsWidthDecrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+159*#Scale#)
Y=(#Inset#+158*#Scale#)
Text=<
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('Columns',-1)"]

[MeterNetworkSettingsWidthFrame]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperFrame | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#)
Y=(#Inset#+157*#Scale#)
W=(#ContentWidth#-194*#Scale#)
H=(20*#Scale#)
Shape=Rectangle (#Scale#/2),(#Scale#/2),(#ContentWidth#-195*#Scale#),(19*#Scale#),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth #Scale#
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('Columns')"]

[MeterNetworkSettingsWidthValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperValue | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#+(#ContentWidth#-194*#Scale#)/2)
Y=(#Inset#+158*#Scale#)
W=(#ContentWidth#-200*#Scale#)
H=(18*#Scale#)
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('Columns')"]

[MeterNetworkSettingsWidthIncrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+#ContentWidth#-9*#Scale#)
Y=(#Inset#+158*#Scale#)
Text=>
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('Columns',1)"]

[MeterNetworkSettingsHeightRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+185*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
; Backing is passive. Labels and separated controls declare their own hit targets.

[MeterNetworkSettingsHeightLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+187*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Minimum height (px)
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('PanelHeight')"]

[MeterNetworkSettingsHeightDecrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+159*#Scale#)
Y=(#Inset#+186*#Scale#)
Text=<
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('PanelHeight',-1)"]

[MeterNetworkSettingsHeightFrame]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperFrame | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#)
Y=(#Inset#+185*#Scale#)
W=(#ContentWidth#-194*#Scale#)
H=(20*#Scale#)
Shape=Rectangle (#Scale#/2),(#Scale#/2),(#ContentWidth#-195*#Scale#),(19*#Scale#),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth #Scale#
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('PanelHeight')"]

[MeterNetworkSettingsHeightValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperValue | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#+(#ContentWidth#-194*#Scale#)/2)
Y=(#Inset#+186*#Scale#)
W=(#ContentWidth#-200*#Scale#)
H=(18*#Scale#)
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('PanelHeight')"]

[MeterNetworkSettingsHeightIncrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+#ContentWidth#-9*#Scale#)
Y=(#Inset#+186*#Scale#)
Text=>
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('PanelHeight',1)"]

[MeterNetworkSettingsLookupsRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+242*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleOutsideLookups()"]

[MeterNetworkSettingsLookupsLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+244*#Scale#)
X=#ContentX#
W=(148*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Public IP, provider, ping
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleOutsideLookups()"]

[MeterNetworkSettingsLookupsValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsValue | StyleNetworkSettingsUI
Y=(#Inset#+242*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-156*#Scale#)
H=(18*#Scale#)
Padding=(3*#Scale#),#Scale#,(3*#Scale#),#Scale#
StringAlign=Left
SolidColor=0,0,0,0
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleOutsideLookups()"]

[MeterNetworkSettingsPingRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+270*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
; Backing is passive. Labels and separated controls declare their own hit targets.

[MeterNetworkSettingsPingLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+272*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Ping every (s)
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('NetworkPingSeconds')"]

[MeterNetworkSettingsPingDecrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+159*#Scale#)
Y=(#Inset#+271*#Scale#)
Text=<
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('NetworkPingSeconds',-1)"]

[MeterNetworkSettingsPingFrame]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperFrame | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#)
Y=(#Inset#+270*#Scale#)
W=(#ContentWidth#-194*#Scale#)
H=(20*#Scale#)
Shape=Rectangle (#Scale#/2),(#Scale#/2),(#ContentWidth#-195*#Scale#),(19*#Scale#),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth #Scale#
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('NetworkPingSeconds')"]

[MeterNetworkSettingsPingValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperValue | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#+(#ContentWidth#-194*#Scale#)/2)
Y=(#Inset#+271*#Scale#)
W=(#ContentWidth#-200*#Scale#)
H=(18*#Scale#)
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('NetworkPingSeconds')"]

[MeterNetworkSettingsPingIncrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+#ContentWidth#-9*#Scale#)
Y=(#Inset#+271*#Scale#)
Text=>
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('NetworkPingSeconds',1)"]

[MeterNetworkSettingsWiFiEnabledRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+355*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleWiFi()"]

[MeterNetworkSettingsWiFiEnabledLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+357*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Wi-Fi queries
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleWiFi()"]

[MeterNetworkSettingsWiFiEnabledValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsValue | StyleNetworkSettingsUI
Y=(#Inset#+355*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-156*#Scale#)
H=(18*#Scale#)
Padding=(3*#Scale#),#Scale#,(3*#Scale#),#Scale#
StringAlign=Left
SolidColor=0,0,0,0
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleWiFi()"]

[MeterNetworkSettingsWiFiIndexRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+383*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
; Backing is passive. Labels and separated controls declare their own hit targets.

[MeterNetworkSettingsWiFiIndexLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+385*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=WLAN source index
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('NetworkWiFiInterface')"]

[MeterNetworkSettingsWiFiIndexDecrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+159*#Scale#)
Y=(#Inset#+384*#Scale#)
Text=<
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('NetworkWiFiInterface',-1)"]

[MeterNetworkSettingsWiFiIndexFrame]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperFrame | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#)
Y=(#Inset#+383*#Scale#)
W=(#ContentWidth#-194*#Scale#)
H=(20*#Scale#)
Shape=Rectangle (#Scale#/2),(#Scale#/2),(#ContentWidth#-195*#Scale#),(19*#Scale#),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth #Scale#
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('NetworkWiFiInterface')"]

[MeterNetworkSettingsWiFiIndexValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperValue | StyleNetworkSettingsUI
X=(#ContentX#+172*#Scale#+(#ContentWidth#-194*#Scale#)/2)
Y=(#Inset#+384*#Scale#)
W=(#ContentWidth#-200*#Scale#)
H=(18*#Scale#)
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "BeginNumberInput('NetworkWiFiInterface')"]

[MeterNetworkSettingsWiFiIndexIncrease]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleSettingsStepperButton | StyleNetworkSettingsUI
X=(#ContentX#+#ContentWidth#-9*#Scale#)
Y=(#Inset#+384*#Scale#)
Text=>
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "AdjustNumber('NetworkWiFiInterface',1)"]

[MeterNetworkSettingsLevelIconRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+411*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleWiFiLevelIcon()"]

[MeterNetworkSettingsLevelIconLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+413*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Changing Wi-Fi icon
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleWiFiLevelIcon()"]

[MeterNetworkSettingsLevelIconValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsValue | StyleNetworkSettingsUI
Y=(#Inset#+411*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-156*#Scale#)
H=(18*#Scale#)
Padding=(3*#Scale#),#Scale#,(3*#Scale#),#Scale#
StringAlign=Left
SolidColor=0,0,0,0
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleWiFiLevelIcon()"]

[MeterNetworkSettingsTrafficSection]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsSection | StyleNetworkSettingsUI
Y=(#Inset#+74*#Scale#)
Text=Traffic display

[MeterNetworkSettingsTrafficRule]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleRule | StyleNetworkSettingsUI
Y=(#Inset#+95*#Scale#)

[MeterNetworkSettingsLookupSection]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsSection | StyleNetworkSettingsUI
Y=(#Inset#+215*#Scale#)
Text=Outside lookups

[MeterNetworkSettingsLookupRule]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleRule | StyleNetworkSettingsUI
Y=(#Inset#+236*#Scale#)

[MeterNetworkSettingsWiFiSection]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsSection | StyleNetworkSettingsUI
Y=(#Inset#+328*#Scale#)
Text=Wi-Fi source

[MeterNetworkSettingsWiFiRule]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleRule | StyleNetworkSettingsUI
Y=(#Inset#+349*#Scale#)

[MeterNetworkSettingsSpeedLogSection]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsSection | StyleNetworkSettingsUI
Y=(#Inset#+463*#Scale#)
Text=Speed test

[MeterNetworkSettingsSpeedLogRule]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleRule | StyleNetworkSettingsUI
Y=(#Inset#+484*#Scale#)

[MeterNetworkSettingsSpeedLogRow]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsRow | StyleNetworkSettingsUI
Y=(#Inset#+490*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-150*#Scale#)
H=(20*#Scale#)
Shape=Rectangle 0,0,(#ContentWidth#-150*#Scale#),(20*#Scale#) | Fill Color #GraphBackgroundColor# | StrokeWidth 0
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleSpeedLog()"]

[MeterNetworkSettingsSpeedLogLabel]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsLabel | StyleNetworkSettingsUI
Y=(#Inset#+492*#Scale#)
X=#ContentX#
W=(144*#Scale#)
H=(18*#Scale#)
Padding=0,0,0,0
Text=Log CLI results (CSV)
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleSpeedLog()"]

[MeterNetworkSettingsSpeedLogValue]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsValue | StyleNetworkSettingsUI
Y=(#Inset#+490*#Scale#)
X=(#ContentX#+150*#Scale#)
W=(#ContentWidth#-156*#Scale#)
H=(18*#Scale#)
Padding=(3*#Scale#),#Scale#,(3*#Scale#),#Scale#
StringAlign=Left
SolidColor=0,0,0,0
Text=...
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ToggleSpeedLog()"]

[MeterNetworkSettingsSpeedSetupHint]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleLabel | StyleNetworkSettingsUI
X=#ContentX#
Y=(#Inset#+516*#Scale#)
W=#ContentWidth#
H=(18*#Scale#)
Text=The meter's own test needs Ookla's CLI.

[MeterNetworkSettingsSpeedSetupSteps]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleLabel | StyleNetworkSettingsUI
X=#ContentX#
Y=(#Inset#+534*#Scale#)
W=#ContentWidth#
H=(18*#Scale#)
Text=Run speedtest once, then restart Rainmeter.

[MeterNetworkSettingsSpeedSetupGet]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleButton | StyleSecondaryButton | StyleNetworkSettingsUI
X=(#ContentX#+(#ContentWidth#-4*#Scale#)/4)
Y=(#Inset#+568*#Scale#)
W=((#ContentWidth#-4*#Scale#)/2)
H=(24*#Scale#)
Padding=0,0,0,0
StringAlign=CenterCenter
SolidColor=#GraphBackgroundColor#
Text=Get Speedtest CLI
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "GetSpeedtestCli()"]

[MeterNetworkSettingsSpeedSetupWeb]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleButton | StyleSecondaryButton | StyleNetworkSettingsUI
X=(#ContentX#+((#ContentWidth#-4*#Scale#)/2+4*#Scale#)+(#ContentWidth#-4*#Scale#)/4)
Y=(#Inset#+568*#Scale#)
W=((#ContentWidth#-4*#Scale#)/2)
H=(24*#Scale#)
Padding=0,0,0,0
StringAlign=CenterCenter
SolidColor=#GraphBackgroundColor#
Text=Test on web
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "WebTest()"]

[MeterNetworkSettingsActionsSection]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleUtilitySettingsSection | StyleNetworkSettingsUI
Y=(#Inset#+591*#Scale#)
Text=Open and apply

[MeterNetworkSettingsActionsRule]
Meter=Shape
Container=MeterScrollBody
MeterStyle=StyleRule | StyleNetworkSettingsUI
Y=(#Inset#+612*#Scale#)

[MeterNetworkSettingsLookupHint]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleLabel | StyleNetworkSettingsUI
X=#ContentX#
Y=(#Inset#+298*#Scale#)
W=#ContentWidth#
H=(18*#Scale#)
Text=On asks ipwho.is and pings 1.1.1.1.

[MeterNetworkSettingsWiFiHint]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleLabel | StyleNetworkSettingsUI
X=#ContentX#
Y=(#Inset#+439*#Scale#)
W=#ContentWidth#
H=(18*#Scale#)
Text=WLAN index is not the adapter: check the SSID.

[MeterNetworkSettingsStatus]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleLabel | StyleNetworkSettingsUI
X=#ContentX#
Y=(#Inset#+684*#Scale#)
W=#ContentWidth#
H=(18*#Scale#)
Text=Changes save immediately. File edits need Apply.

[MeterNetworkSettingsIndependence]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleLabel | StyleNetworkSettingsUI
X=#ContentX#
Y=(#Inset#+702*#Scale#)
W=#ContentWidth#
H=(18*#Scale#)
Text=Closing settings leaves Network running.

[MeterNetworkSettingsOpenNetwork]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleButton | StyleSecondaryButton | StyleNetworkSettingsUI
X=(#ContentX#+(#ContentWidth#-4*#Scale#)/4)
Y=(#Inset#+630*#Scale#)
W=((#ContentWidth#-4*#Scale#)/2)
H=(24*#Scale#)
Padding=0,0,0,0
StringAlign=CenterCenter
SolidColor=#GraphBackgroundColor#
Text=Show Network
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "OpenPanel('Network')"]

[MeterNetworkSettingsSpeedLogOpen]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleButton | StyleSecondaryButton | StyleNetworkSettingsUI
X=(#ContentX#+((#ContentWidth#-4*#Scale#)/2+4*#Scale#)+(#ContentWidth#-4*#Scale#)/4)
Y=(#Inset#+630*#Scale#)
W=((#ContentWidth#-4*#Scale#)/2)
H=(24*#Scale#)
Padding=0,0,0,0
StringAlign=CenterCenter
SolidColor=#GraphBackgroundColor#
Text=Open speed log
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "OpenLog()"]

[MeterNetworkSettingsOpenFile]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleButton | StyleSecondaryButton | StyleNetworkSettingsUI
X=(#ContentX#+0*((#ContentWidth#-4*#Scale#)/2+4*#Scale#)+(#ContentWidth#-4*#Scale#)/4)
Y=(#Inset#+662*#Scale#)
W=((#ContentWidth#-4*#Scale#)/2)
H=(24*#Scale#)
Padding=0,0,0,0
StringAlign=CenterCenter
SolidColor=#GraphBackgroundColor#
Text=Edit settings file
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "OpenFile()"]

[MeterNetworkSettingsApplyFile]
Meter=String
Container=MeterScrollBody
MeterStyle=StyleButton | StyleNetworkSettingsUI
X=(#ContentX#+1*((#ContentWidth#-4*#Scale#)/2+4*#Scale#)+(#ContentWidth#-4*#Scale#)/4)
Y=(#Inset#+662*#Scale#)
W=((#ContentWidth#-4*#Scale#)/2)
H=(24*#Scale#)
Padding=0,0,0,0
StringAlign=CenterCenter
SolidColor=#GraphBackgroundColor#
Text=Apply saved file
LeftMouseUpAction=[!CommandMeasure MeasureNetworkSettings "ApplyFile()"]
