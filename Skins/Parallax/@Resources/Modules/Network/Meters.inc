; Original compact Network instrument; inherits shared appearance revision 2.
[MeterNetworkBounds]
Meter=Image
MeterStyle=StyleBounds

[MeterNetworkPanel]
Meter=Shape
MeterStyle=StylePanel

; Original three-node icon on a 14x14 canvas. All geometry follows title size.
[MeterNetworkIcon]
Meter=Shape
X=#ContentX#
Y=(Round(#TitleRowCenterY#-#TitleIconSize#/2))
W=#TitleIconSize#
H=#TitleIconSize#
Shape=Rectangle (5*#TitleIconScale#),(0.5*#TitleIconScale#),(4*#TitleIconScale#),(3*#TitleIconScale#) | Fill Color #AccentColor# | StrokeWidth 0
Shape2=Line (7*#TitleIconScale#),(3.5*#TitleIconScale#),(7*#TitleIconScale#),(6.5*#TitleIconScale#) | Stroke Color #AccentColor# | StrokeWidth #TitleIconScale#
Shape3=Line (2*#TitleIconScale#),(6.5*#TitleIconScale#),(12*#TitleIconScale#),(6.5*#TitleIconScale#) | Stroke Color #AccentColor# | StrokeWidth #TitleIconScale#
Shape4=Line (2*#TitleIconScale#),(6.5*#TitleIconScale#),(2*#TitleIconScale#),(10.5*#TitleIconScale#) | Stroke Color #AccentColor# | StrokeWidth #TitleIconScale#
Shape5=Line (12*#TitleIconScale#),(6.5*#TitleIconScale#),(12*#TitleIconScale#),(10.5*#TitleIconScale#) | Stroke Color #AccentColor# | StrokeWidth #TitleIconScale#
Shape6=Rectangle 0,(10.5*#TitleIconScale#),(4*#TitleIconScale#),(3*#TitleIconScale#) | Fill Color #AccentColor# | StrokeWidth 0
Shape7=Rectangle (10*#TitleIconScale#),(10.5*#TitleIconScale#),(4*#TitleIconScale#),(3*#TitleIconScale#) | Fill Color #AccentColor# | StrokeWidth 0
UpdateDivider=-1
AntiAlias=1

[MeterNetworkTitle]
Meter=String
MeterStyle=StyleTitle | StyleTitleRow
X=(#ContentX#+#TitleIconSize#+#TitleIconGap#)
W=(#ContentWidth#-#TitleIconSize#-#TitleIconGap#-44*#Scale#)
Text=Network Meter
; Static text: drawn from the refresh update, never changed afterwards.
UpdateDivider=-1

; Settings gear in the header's right corner, shown while the pointer is over the
; skin in place of the signal value (Network.ini MouseOver/LeaveAction), like the
; CPU meter's gear. Hidden meters have no mouse hit target. Same eight-tooth
; gear as the other utilities.
[MeterNetworkOptions]
Meter=Shape
X=(#ContentX#+#ContentWidth#-18*#Scale#)
Y=(#TitleRowCenterY#-9*#Scale#)
W=(18*#Scale#)
H=(18*#Scale#)
Shape=Path GearPath | Fill Color #AccentColor# | StrokeWidth 0
Shape2=Ellipse (9*#Scale#),(9*#Scale#),(2.5*#Scale#),(2.5*#Scale#) | Fill Color #BackgroundColor# | StrokeWidth 0
GearPath=(9.000*#Scale#),(3.300*#Scale#) | LineTo (10.444*#Scale#),(1.742*#Scale#) | LineTo (11.832*#Scale#),(2.163*#Scale#) | LineTo (12.167*#Scale#),(4.261*#Scale#) | LineTo (13.031*#Scale#),(4.969*#Scale#) | LineTo (15.153*#Scale#),(4.889*#Scale#) | LineTo (15.837*#Scale#),(6.168*#Scale#) | LineTo (14.590*#Scale#),(7.888*#Scale#) | LineTo (14.700*#Scale#),(9.000*#Scale#) | LineTo (16.258*#Scale#),(10.444*#Scale#) | LineTo (15.837*#Scale#),(11.832*#Scale#) | LineTo (13.739*#Scale#),(12.167*#Scale#) | LineTo (13.031*#Scale#),(13.031*#Scale#) | LineTo (13.111*#Scale#),(15.153*#Scale#) | LineTo (11.832*#Scale#),(15.837*#Scale#) | LineTo (10.112*#Scale#),(14.590*#Scale#) | LineTo (9.000*#Scale#),(14.700*#Scale#) | LineTo (7.556*#Scale#),(16.258*#Scale#) | LineTo (6.168*#Scale#),(15.837*#Scale#) | LineTo (5.833*#Scale#),(13.739*#Scale#) | LineTo (4.969*#Scale#),(13.031*#Scale#) | LineTo (2.847*#Scale#),(13.111*#Scale#) | LineTo (2.163*#Scale#),(11.832*#Scale#) | LineTo (3.410*#Scale#),(10.112*#Scale#) | LineTo (3.300*#Scale#),(9.000*#Scale#) | LineTo (1.742*#Scale#),(7.556*#Scale#) | LineTo (2.163*#Scale#),(6.168*#Scale#) | LineTo (4.261*#Scale#),(5.833*#Scale#) | LineTo (4.969*#Scale#),(4.969*#Scale#) | LineTo (4.889*#Scale#),(2.847*#Scale#) | LineTo (6.168*#Scale#),(2.163*#Scale#) | LineTo (7.888*#Scale#),(3.410*#Scale#) | ClosePath 1
UpdateDivider=-1
AntiAlias=1
Hidden=1
MouseActionCursor=1
LeftMouseUpAction=[!ActivateConfig "Parallax\Network\Settings" "Settings.ini"]

; Live readouts sit in the connection block, on one row under the signal bar:
; down caret + IN, up caret + OUT, using the Disk meter's chevron glyphs (10 px
; box, 2 px strokes). The graph below is separate from them.
[MeterNetworkInCaret]
Meter=Shape
X=#ContentX#
Y=(#NetworkLower#+34*#Scale#+#DataBarThicknessPx#)
W=(10*#Scale#)
H=(10*#Scale#)
Shape=Line (1*#Scale#),(3*#Scale#),(4*#Scale#),(6*#Scale#) | Stroke Color #NetworkInColor# | StrokeWidth (Max(1,2*#Scale#))
Shape2=Line (4*#Scale#),(6*#Scale#),(7*#Scale#),(3*#Scale#) | Stroke Color #NetworkInColor# | StrokeWidth (Max(1,2*#Scale#))
UpdateDivider=-1
AntiAlias=1

[MeterNetworkInRate]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#ContentX#+11*#Scale#)
Y=(#NetworkLower#+30*#Scale#+#DataBarThicknessPx#)
W=(#ContentWidth#/2-11*#Scale#)
H=(18*#Scale#)
FontColor=#NetworkInColor#
Text=--

[MeterNetworkOutCaret]
Meter=Shape
X=(#ContentX#+#ContentWidth#/2)
Y=(#NetworkLower#+34*#Scale#+#DataBarThicknessPx#)
W=(10*#Scale#)
H=(10*#Scale#)
Shape=Line (1*#Scale#),(6*#Scale#),(4*#Scale#),(3*#Scale#) | Stroke Color #NetworkOutColor# | StrokeWidth (Max(1,2*#Scale#))
Shape2=Line (4*#Scale#),(3*#Scale#),(7*#Scale#),(6*#Scale#) | Stroke Color #NetworkOutColor# | StrokeWidth (Max(1,2*#Scale#))
UpdateDivider=-1
AntiAlias=1

[MeterNetworkOutRate]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#ContentX#+#ContentWidth#/2+11*#Scale#)
Y=(#NetworkLower#+30*#Scale#+#DataBarThicknessPx#)
W=(#ContentWidth#/2-11*#Scale#)
H=(18*#Scale#)
FontColor=#NetworkOutColor#
Text=--

; The speed test row, directly under the live speeds: a click runs Ookla's CLI and
; shows its result, or opens the test site in the browser and keeps the peak in and
; out this meter sees. Nothing runs until a click. One transparent hit area covers
; the row.
[MeterNetworkSpeedHit]
Meter=Image
X=#ContentX#
Y=(#NetworkLower#+48*#Scale#+#DataBarThicknessPx#)
W=#ContentWidth#
H=(18*#Scale#)
SolidColor=0,0,0,1
UpdateDivider=-1
MouseActionCursor=1
LeftMouseUpAction=[!CommandMeasure MeasureNetworkController "SpeedClick()"]

[MeterNetworkSpeedIcon]
Meter=Shape
Group=ParallaxIdleFreeze
X=#ContentX#
Y=(#NetworkLower#+48*#Scale#+#DataBarThicknessPx#)
W=(16*#Scale#)
H=(18*#Scale#)
Play=(6*#Scale#),(5.5*#Scale#) | LineTo (11.5*#Scale#),(9*#Scale#) | LineTo (6*#Scale#),(12.5*#Scale#) | ClosePath 1
Stop=(5.5*#Scale#),(6.5*#Scale#) | LineTo (10.5*#Scale#),(6.5*#Scale#) | LineTo (10.5*#Scale#),(11.5*#Scale#) | LineTo (5.5*#Scale#),(11.5*#Scale#) | ClosePath 1
Shape=Ellipse (8*#Scale#),(9*#Scale#),(7*#Scale#) | Fill Color 0,0,0,1 | StrokeWidth (1*#Scale#) | Stroke Color #AccentColor#
Shape2=Path Play | Fill Color #AccentColor# | StrokeWidth 0
MouseActionCursor=1
MouseOverAction=[!CommandMeasure MeasureNetworkController "SpeedHover(1)"]
MouseLeaveAction=[!CommandMeasure MeasureNetworkController "SpeedHover(0)"]
LeftMouseUpAction=[!CommandMeasure MeasureNetworkController "SpeedClick()"]

[MeterNetworkSpeedLabel]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#ContentX#+19*#Scale#)
Y=(#NetworkLower#+48*#Scale#+#DataBarThicknessPx#)
W=(66*#Scale#)
H=(18*#Scale#)
Text=Speed test
MouseActionCursor=1
LeftMouseUpAction=[!CommandMeasure MeasureNetworkController "SpeedClick()"]

; "in / out unit" while testing and after; the two numbers take the traffic colors.
[MeterNetworkSpeedValue]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#ContentX#+#ContentWidth#)
Y=(#NetworkLower#+48*#Scale#+#DataBarThicknessPx#)
W=(#ContentWidth#-85*#Scale#)
H=(18*#Scale#)
StringAlign=Right
FontColor=#TextColor#
InlineSetting=Color | #NetworkInColor#
InlinePattern=^([0-9.]+) /
InlineSetting2=Color | #NetworkOutColor#
InlinePattern2=/ ([0-9.]+)
Text=Click to run
MouseActionCursor=1
LeftMouseUpAction=[!CommandMeasure MeasureNetworkController "SpeedClick()"]

[MeterNetworkTrafficRule]
Meter=Shape
MeterStyle=StyleRule
Y=(#NetworkLower#+70*#Scale#+#DataBarThicknessPx#)

; One graph at the suite's shared graph height, IN and OUT overlaid on one grid.
; Network.lua rescales its axis to the largest sample in the 60-sample window
; (1-2-5 steps in the display units); the scale is not printed.
[MeterNetworkGrid]
Meter=Shape
X=#ContentX#
Y=(#NetworkLower#+76*#Scale#+#DataBarThicknessPx#)
W=#ContentWidth#
H=(#NetworkGraphHeight#*#Scale#)
Shape=Rectangle 0.5,0.5,(#ContentWidth#-1),(#NetworkGraphHeight#*#Scale#-1),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth 1
Shape2=Line 1,(#NetworkGraphHeight#*#Scale#/4),(#ContentWidth#-1),(#NetworkGraphHeight#*#Scale#/4) | Stroke Color #GridColor# | StrokeWidth 1
Shape3=Line 1,(#NetworkGraphHeight#*#Scale#/2),(#ContentWidth#-1),(#NetworkGraphHeight#*#Scale#/2) | Stroke Color #GridColor# | StrokeWidth 1
Shape4=Line 1,(3*#NetworkGraphHeight#*#Scale#/4),(#ContentWidth#-1),(3*#NetworkGraphHeight#*#Scale#/4) | Stroke Color #GridColor# | StrokeWidth 1
UpdateDivider=-1
AntiAlias=1

[MeterNetworkInGraph]
Meter=Shape
Group=ParallaxIdleFreeze
X=#ContentX#
Y=(#NetworkLower#+76*#Scale#+#DataBarThicknessPx#)
W=#ContentWidth#
H=(#NetworkGraphHeight#*#Scale#)
Shape=Rectangle 0,0,#ContentWidth#,(#NetworkGraphHeight#*#Scale#) | Fill Color 0,0,0,0 | StrokeWidth 0
Shape2=Path History | Stroke Color #NetworkInColor# | StrokeWidth #Scale# | Fill Color 0,0,0,0
; Network.lua's !SetOption of History/Shape2 forces a one-shot re-read on change.
History=1,1 | LineTo 1,1
AntiAlias=1

; Drawn over the IN trace on the same grid and scale.
[MeterNetworkOutGraph]
Meter=Shape
Group=ParallaxIdleFreeze
X=#ContentX#
Y=(#NetworkLower#+76*#Scale#+#DataBarThicknessPx#)
W=#ContentWidth#
H=(#NetworkGraphHeight#*#Scale#)
Shape=Rectangle 0,0,#ContentWidth#,(#NetworkGraphHeight#*#Scale#) | Fill Color 0,0,0,0 | StrokeWidth 0
Shape2=Path History | Stroke Color #NetworkOutColor# | StrokeWidth #Scale# | Fill Color 0,0,0,0
; Network.lua's !SetOption of History/Shape2 forces a one-shot re-read on change.
History=1,1 | LineTo 1,1
AntiAlias=1
