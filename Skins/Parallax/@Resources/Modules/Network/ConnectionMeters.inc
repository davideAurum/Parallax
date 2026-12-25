[StyleConnectionLabel]
MeterStyle=StyleLabel
H=(18*#Scale#)
; Static row labels: drawn from the refresh update, never changed afterwards.
UpdateDivider=-1

[StyleConnectionValue]
MeterStyle=StyleLabel
H=(18*#Scale#)
StringAlign=Right
FontColor=#TextColor#

; The bar's value in the header's right corner, in the gear's spot while the
; pointer is off the skin (swapped for the gear on hover, like CPU's total):
; Wi-Fi signal or link use, in the bar row's color.
[MeterConnectionHeaderSignal]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleTitle | StyleTitleRow
X=(#ContentX#+#ContentWidth#)
W=(44*#Scale#)
StringAlign=RightCenter
FontSize=(#FontSize#*#Scale#)
FontColor=#MutedColor#
Text=--
; Two sections of six 18 px rows, the same on every connection, each in its own
; box: the network and internet (this one), then this PC (MeterConnectionPCBox).
; Connection.lua fills the text. Lines 1 and 2 of the second section leave room
; on their left for the two-row connection icon.
[MeterConnectionIdentity]
Meter=Shape
X=#ContentX#
Y=(#Inset#+30*#Scale#)
W=#NetworkLeftW#
H=#NetworkBoxHeight#
Shape=Rectangle 0.5,0.5,(#NetworkLeftW#-1),(#NetworkBoxHeight#-1),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth 1
UpdateDivider=-1

; The rule between the sections; at two columns they sit side by side without it.
[MeterConnectionSectionRule]
Meter=Shape
MeterStyle=StyleRule
Y=(#Inset#+146*#Scale#)
Hidden=(#NetworkTwo#)

[MeterConnectionPCBox]
Meter=Shape
X=#NetworkPCX#
Y=(#NetworkPCY#-2*#Scale#)
W=#NetworkPCW#
H=#NetworkBoxHeight#
Shape=Rectangle 0.5,0.5,(#NetworkPCW#-1),(#NetworkBoxHeight#-1),(2*#Scale#) | Fill Color #GraphBackgroundColor# | Stroke Color #BorderColor# | StrokeWidth 1
UpdateDivider=-1

[MeterConnectionInternetLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkLeftX#+2*#Scale#)
Y=(#Inset#+32*#Scale#)
W=(54*#Scale#)
Text=Internet

[MeterConnectionInternet]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkLeftX#+#NetworkLeftW#-1*#Scale#)
Y=(#Inset#+32*#Scale#)
W=(#NetworkLeftW#-58*#Scale#)
Text=--

; Public IP, Provider and Ping are outside lookups: "Off" until switched on.
[MeterConnectionPublicIPLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkLeftX#+2*#Scale#)
Y=(#Inset#+50*#Scale#)
W=(56*#Scale#)
Text=Public IP

[MeterConnectionPublicIP]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkLeftX#+#NetworkLeftW#)
Y=(#Inset#+50*#Scale#)
W=(#NetworkLeftW#-58*#Scale#)
Text=Off

[MeterConnectionProviderLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkLeftX#+2*#Scale#)
Y=(#Inset#+68*#Scale#)
W=(55*#Scale#)
Text=Provider

[MeterConnectionProvider]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkLeftX#+#NetworkLeftW#-1*#Scale#)
Y=(#Inset#+68*#Scale#)
W=(#NetworkLeftW#-58*#Scale#)
Text=Off

[MeterConnectionPingLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkLeftX#+2*#Scale#)
Y=(#Inset#+86*#Scale#)
W=(34*#Scale#)
Text=Ping

[MeterConnectionPing]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkLeftX#+#NetworkLeftW#-1*#Scale#)
Y=(#Inset#+86*#Scale#)
W=(#NetworkLeftW#-38*#Scale#)
Text=Off

[MeterConnectionGatewayLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkLeftX#+2*#Scale#)
Y=(#Inset#+104*#Scale#)
W=(55*#Scale#)
Text=Gateway

[MeterConnectionGateway]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkLeftX#+#NetworkLeftW#-1*#Scale#)
Y=(#Inset#+104*#Scale#)
W=(#NetworkLeftW#-58*#Scale#)
Text=--

[MeterConnectionDNSLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkLeftX#+2*#Scale#)
Y=(#Inset#+122*#Scale#)
W=(30*#Scale#)
Text=DNS

[MeterConnectionDNS]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkLeftX#+#NetworkLeftW#-1*#Scale#)
Y=(#Inset#+122*#Scale#)
W=(#NetworkLeftW#-34*#Scale#)
Text=--

[MeterConnectionLine1]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#NetworkPCX#+32*#Scale#)
Y=(#NetworkPCY#+0*#Scale#)
W=(#NetworkPCW#-36*#Scale#)
H=(18*#Scale#)
FontColor=#AccentColor#
Text=Resolving adapter...

[MeterConnectionLine2]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#NetworkPCX#+32*#Scale#)
Y=(#NetworkPCY#+18*#Scale#)
W=(#NetworkPCW#-36*#Scale#)
H=(18*#Scale#)
FontColor=#AccentColor#
Text=--

; The two-row connection icon: Lucide's 24-unit canvas drawn 24 logical px
; (Icons/Lucide/README.md). Connection.lua shows exactly one of them.
[StyleConnectionGlyph]
X=(#NetworkPCX#+4*#Scale#)
Y=(#NetworkPCY#+6*#Scale#)
W=(24*#Scale#)
H=(24*#Scale#)
Hidden=1
AntiAlias=1
UpdateDivider=-1

[MeterConnectionGlyphWifi]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Ellipse (12*#Scale#),(20*#Scale#),(1*#Scale#),(1*#Scale#) | Fill Color #AccentColor# | StrokeWidth 0
Shape2=Path P2 | Extend IconStroke
Shape3=Path P3 | Extend IconStroke
Shape4=Path P4 | Extend IconStroke
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
P2=(2*#Scale#),(8.82*#Scale#) | ArcTo (22*#Scale#),(8.82*#Scale#),(15*#Scale#),(15*#Scale#),0,0,0
P3=(5*#Scale#),(12.859*#Scale#) | ArcTo (19*#Scale#),(12.859*#Scale#),(10*#Scale#),(10*#Scale#),0,0,0
P4=(8.5*#Scale#),(16.429*#Scale#) | ArcTo (15.5*#Scale#),(16.429*#Scale#),(5*#Scale#),(5*#Scale#),0,0,0

[MeterConnectionGlyphWifiZero]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Ellipse (12*#Scale#),(20*#Scale#),(1*#Scale#),(1*#Scale#) | Fill Color #AccentColor# | StrokeWidth 0
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round

[MeterConnectionGlyphWifiLow]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Ellipse (12*#Scale#),(20*#Scale#),(1*#Scale#),(1*#Scale#) | Fill Color #AccentColor# | StrokeWidth 0
Shape2=Path P2 | Extend IconStroke
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
P2=(8.5*#Scale#),(16.429*#Scale#) | ArcTo (15.5*#Scale#),(16.429*#Scale#),(5*#Scale#),(5*#Scale#),0,0,0

[MeterConnectionGlyphWifiHigh]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Ellipse (12*#Scale#),(20*#Scale#),(1*#Scale#),(1*#Scale#) | Fill Color #AccentColor# | StrokeWidth 0
Shape2=Path P2 | Extend IconStroke
Shape3=Path P3 | Extend IconStroke
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
P2=(5*#Scale#),(12.859*#Scale#) | ArcTo (19*#Scale#),(12.859*#Scale#),(10*#Scale#),(10*#Scale#),0,0,0
P3=(8.5*#Scale#),(16.429*#Scale#) | ArcTo (15.5*#Scale#),(16.429*#Scale#),(5*#Scale#),(5*#Scale#),0,0,0

[MeterConnectionGlyphWifiOff]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Ellipse (12*#Scale#),(20*#Scale#),(1*#Scale#),(1*#Scale#) | Fill Color #AccentColor# | StrokeWidth 0
Shape2=Path P2 | Extend IconStroke
Shape3=Path P3 | Extend IconStroke
Shape4=Path P4 | Extend IconStroke
Shape5=Path P5 | Extend IconStroke
Shape6=Path P6 | Extend IconStroke
Shape7=Line (2*#Scale#),(2*#Scale#),(22*#Scale#),(22*#Scale#) | Extend IconStroke
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
P2=(8.5*#Scale#),(16.429*#Scale#) | ArcTo (15.5*#Scale#),(16.429*#Scale#),(5*#Scale#),(5*#Scale#),0,0,0
P3=(5*#Scale#),(12.859*#Scale#) | ArcTo (10.17*#Scale#),(10.169*#Scale#),(10*#Scale#),(10*#Scale#),0,0,0
P4=(19*#Scale#),(12.859*#Scale#) | ArcTo (16.993*#Scale#),(11.336*#Scale#),(10*#Scale#),(10*#Scale#),0,1,0
P5=(2*#Scale#),(8.82*#Scale#) | ArcTo (6.177*#Scale#),(6.177*#Scale#),(15*#Scale#),(15*#Scale#),0,0,0
P6=(22*#Scale#),(8.82*#Scale#) | ArcTo (10.712*#Scale#),(5.056*#Scale#),(15*#Scale#),(15*#Scale#),0,1,0

[MeterConnectionGlyphWifiCog]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Line (14.305*#Scale#),(19.53*#Scale#),(15.228*#Scale#),(19.148*#Scale#) | Extend IconStroke
Shape2=Line (15.228*#Scale#),(16.852*#Scale#),(14.305*#Scale#),(16.469*#Scale#) | Extend IconStroke
Shape3=Line (16.852*#Scale#),(15.228*#Scale#),(16.469*#Scale#),(14.305*#Scale#) | Extend IconStroke
Shape4=Line (16.852*#Scale#),(20.772*#Scale#),(16.469*#Scale#),(21.696*#Scale#) | Extend IconStroke
Shape5=Line (19.148*#Scale#),(15.228*#Scale#),(19.531*#Scale#),(14.305*#Scale#) | Extend IconStroke
Shape6=Line (19.53*#Scale#),(21.696*#Scale#),(19.148*#Scale#),(20.772*#Scale#) | Extend IconStroke
Shape7=Path P7 | Extend IconStroke
Shape8=Line (20.772*#Scale#),(16.852*#Scale#),(21.696*#Scale#),(16.469*#Scale#) | Extend IconStroke
Shape9=Line (20.772*#Scale#),(19.148*#Scale#),(21.696*#Scale#),(19.531*#Scale#) | Extend IconStroke
Shape10=Path P10 | Extend IconStroke
Shape11=Path P11 | Extend IconStroke
Shape12=Ellipse (18*#Scale#),(18*#Scale#),(3*#Scale#),(3*#Scale#) | Extend IconStroke
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
P7=(2*#Scale#),(7.82*#Scale#) | ArcTo (22*#Scale#),(7.82*#Scale#),(15*#Scale#),(15*#Scale#),0,0,0
P10=(5*#Scale#),(11.858*#Scale#) | ArcTo (16.5*#Scale#),(10.073*#Scale#),(10*#Scale#),(10*#Scale#),0,0,0
P11=(8.5*#Scale#),(15.429*#Scale#) | ArcTo (10.913*#Scale#),(14.119*#Scale#),(5*#Scale#),(5*#Scale#),0,0,0

[MeterConnectionGlyphEthernetPort]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Line (10*#Scale#),(8*#Scale#),(10*#Scale#),(9*#Scale#) | Extend IconStroke
Shape2=Line (14*#Scale#),(8*#Scale#),(14*#Scale#),(9*#Scale#) | Extend IconStroke
Shape3=Line (18*#Scale#),(8*#Scale#),(18*#Scale#),(9*#Scale#) | Extend IconStroke
Shape4=Path P4 | Extend IconStroke
Shape5=Line (6*#Scale#),(8*#Scale#),(6*#Scale#),(9*#Scale#) | Extend IconStroke
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
P4=(19*#Scale#),(17*#Scale#) | ArcTo (17.235*#Scale#),(18.059*#Scale#),(2*#Scale#),(2*#Scale#),0,1,0 | LineTo (16.765*#Scale#),(18.941*#Scale#) | ArcTo (15*#Scale#),(20*#Scale#),(2*#Scale#),(2*#Scale#),0,0,0 | LineTo (9*#Scale#),(20*#Scale#) | ArcTo (7.235*#Scale#),(18.941*#Scale#),(2*#Scale#),(2*#Scale#),0,0,0 | LineTo (6.765*#Scale#),(18.059*#Scale#) | ArcTo (5*#Scale#),(17*#Scale#),(2*#Scale#),(2*#Scale#),0,1,0 | LineTo (4*#Scale#),(17*#Scale#) | ArcTo (2*#Scale#),(15*#Scale#),(2*#Scale#),(2*#Scale#),0,0,0 | LineTo (2*#Scale#),(6*#Scale#) | ArcTo (4*#Scale#),(4*#Scale#),(2*#Scale#),(2*#Scale#),0,0,0 | LineTo (20*#Scale#),(4*#Scale#) | ArcTo (22*#Scale#),(6*#Scale#),(2*#Scale#),(2*#Scale#),0,0,0 | LineTo (22*#Scale#),(15*#Scale#) | ArcTo (20*#Scale#),(17*#Scale#),(2*#Scale#),(2*#Scale#),0,0,0 | ClosePath 1

[MeterConnectionGlyphNetwork]
Meter=Shape
MeterStyle=StyleConnectionGlyph
Shape=Rectangle (16*#Scale#),(16*#Scale#),(6*#Scale#),(6*#Scale#),(1*#Scale#) | Extend IconStroke
Shape2=Rectangle (2*#Scale#),(16*#Scale#),(6*#Scale#),(6*#Scale#),(1*#Scale#) | Extend IconStroke
Shape3=Rectangle (9*#Scale#),(2*#Scale#),(6*#Scale#),(6*#Scale#),(1*#Scale#) | Extend IconStroke
Shape4=Path P4 | Extend IconStroke
Shape5=Line (12*#Scale#),(12*#Scale#),(12*#Scale#),(8*#Scale#) | Extend IconStroke
IconStroke=Fill Color 0,0,0,0 | Stroke Color #AccentColor# | StrokeWidth (2*#Scale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
P4=(5*#Scale#),(16*#Scale#) | LineTo (5*#Scale#),(13*#Scale#) | ArcTo (6*#Scale#),(12*#Scale#),(1*#Scale#),(1*#Scale#),0,0,0 | LineTo (18*#Scale#),(12*#Scale#) | ArcTo (19*#Scale#),(13*#Scale#),(1*#Scale#),(1*#Scale#),0,0,0 | LineTo (19*#Scale#),(16*#Scale#)

; Adapter model name on its own full-width row; also opens the Network settings.
[MeterConnectionName]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#NetworkPCX#+4*#Scale#)
Y=(#NetworkPCY#+36*#Scale#)
W=(#NetworkPCW#-8*#Scale#)
H=(18*#Scale#)
FontColor=#TextColor#
Text=Adapter information
MouseActionCursor=1
LeftMouseUpAction=[!ActivateConfig "Parallax\Network\Settings" "Settings.ini"]

[MeterConnectionIPLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkPCX#+2*#Scale#)
Y=(#NetworkPCY#+54*#Scale#)
W=(50*#Scale#)
Text=Local IP

[MeterConnectionIP]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkPCX#+#NetworkPCW#-1*#Scale#)
Y=(#NetworkPCY#+54*#Scale#)
W=(#NetworkPCW#-54*#Scale#)
Text=--

[MeterConnectionMACLabel]
Meter=String
MeterStyle=StyleLabel | StyleConnectionLabel
X=(#NetworkPCX#+2*#Scale#)
Y=(#NetworkPCY#+72*#Scale#)
W=(34*#Scale#)
Text=MAC

[MeterConnectionMAC]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkPCX#+#NetworkPCW#-1*#Scale#)
Y=(#NetworkPCY#+72*#Scale#)
W=(#NetworkPCW#-38*#Scale#)
Text=--

; Link speed on one row: receive in the left half, transmit in the right, each
; led by a Lucide phone icon (Icons/Lucide/README.md). A value wider than its half clips.
[MeterConnectionRxIcon]
Meter=Shape
X=(#NetworkPCX#+3*#Scale#)
Y=(#NetworkPCY#+92*#Scale#)
W=(14*#Scale#)
H=(14*#Scale#)
Shape=Path PhoneHandset | Extend PhoneStroke
Shape2=Path PhoneArrow | Extend PhoneStroke
Shape3=Line (22*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(16*#NetworkPhoneScale#),(8*#NetworkPhoneScale#) | Extend PhoneStroke
PhoneStroke=Fill Color 0,0,0,0 | Stroke Color #NetworkInColor# | StrokeWidth (2*#NetworkPhoneScale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
PhoneHandset=(13.832*#NetworkPhoneScale#),(16.568*#NetworkPhoneScale#) | ArcTo (15.045*#NetworkPhoneScale#),(16.265*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),0,1,0 | LineTo (15.4*#NetworkPhoneScale#),(15.8*#NetworkPhoneScale#) | ArcTo (17*#NetworkPhoneScale#),(15*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (20*#NetworkPhoneScale#),(15*#NetworkPhoneScale#) | ArcTo (22*#NetworkPhoneScale#),(17*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (22*#NetworkPhoneScale#),(20*#NetworkPhoneScale#) | ArcTo (20*#NetworkPhoneScale#),(22*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | ArcTo (2*#NetworkPhoneScale#),(4*#NetworkPhoneScale#),(18*#NetworkPhoneScale#),(18*#NetworkPhoneScale#),0,0,0 | ArcTo (4*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (7*#NetworkPhoneScale#),(2*#NetworkPhoneScale#) | ArcTo (9*#NetworkPhoneScale#),(4*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (9*#NetworkPhoneScale#),(7*#NetworkPhoneScale#) | ArcTo (8.2*#NetworkPhoneScale#),(8.6*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (7.732*#NetworkPhoneScale#),(8.951*#NetworkPhoneScale#) | ArcTo (7.44*#NetworkPhoneScale#),(10.184*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),0,1,0 | ArcTo (13.832*#NetworkPhoneScale#),(16.568*#NetworkPhoneScale#),(14*#NetworkPhoneScale#),(14*#NetworkPhoneScale#),0,1,0
PhoneArrow=(16*#NetworkPhoneScale#),(2*#NetworkPhoneScale#) | LineTo (16*#NetworkPhoneScale#),(8*#NetworkPhoneScale#) | LineTo (22*#NetworkPhoneScale#),(8*#NetworkPhoneScale#)
UpdateDivider=-1
AntiAlias=1

[MeterConnectionRx]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkPCX#+22*#Scale#)
Y=(#NetworkPCY#+90*#Scale#)
W=(#NetworkPCW#/2-22*#Scale#)
StringAlign=Left
FontColor=#NetworkInColor#
Text=--

[MeterConnectionTxIcon]
Meter=Shape
X=(#NetworkPCX#+#NetworkPCW#/2+1*#Scale#)
Y=(#NetworkPCY#+92*#Scale#)
W=(14*#Scale#)
H=(14*#Scale#)
Shape=Path PhoneHandset | Extend PhoneStroke
Shape2=Path PhoneArrow | Extend PhoneStroke
Shape3=Line (16*#NetworkPhoneScale#),(8*#NetworkPhoneScale#),(22*#NetworkPhoneScale#),(2*#NetworkPhoneScale#) | Extend PhoneStroke
PhoneStroke=Fill Color 0,0,0,0 | Stroke Color #NetworkOutColor# | StrokeWidth (2*#NetworkPhoneScale#) | StrokeStartCap Round | StrokeEndCap Round | StrokeLineJoin Round
PhoneHandset=(13.832*#NetworkPhoneScale#),(16.568*#NetworkPhoneScale#) | ArcTo (15.045*#NetworkPhoneScale#),(16.265*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),0,1,0 | LineTo (15.4*#NetworkPhoneScale#),(15.8*#NetworkPhoneScale#) | ArcTo (17*#NetworkPhoneScale#),(15*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (20*#NetworkPhoneScale#),(15*#NetworkPhoneScale#) | ArcTo (22*#NetworkPhoneScale#),(17*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (22*#NetworkPhoneScale#),(20*#NetworkPhoneScale#) | ArcTo (20*#NetworkPhoneScale#),(22*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | ArcTo (2*#NetworkPhoneScale#),(4*#NetworkPhoneScale#),(18*#NetworkPhoneScale#),(18*#NetworkPhoneScale#),0,0,0 | ArcTo (4*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (7*#NetworkPhoneScale#),(2*#NetworkPhoneScale#) | ArcTo (9*#NetworkPhoneScale#),(4*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (9*#NetworkPhoneScale#),(7*#NetworkPhoneScale#) | ArcTo (8.2*#NetworkPhoneScale#),(8.6*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),(2*#NetworkPhoneScale#),0,0,0 | LineTo (7.732*#NetworkPhoneScale#),(8.951*#NetworkPhoneScale#) | ArcTo (7.44*#NetworkPhoneScale#),(10.184*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),(1*#NetworkPhoneScale#),0,1,0 | ArcTo (13.832*#NetworkPhoneScale#),(16.568*#NetworkPhoneScale#),(14*#NetworkPhoneScale#),(14*#NetworkPhoneScale#),0,1,0
PhoneArrow=(22*#NetworkPhoneScale#),(8*#NetworkPhoneScale#) | LineTo (22*#NetworkPhoneScale#),(2*#NetworkPhoneScale#) | LineTo (16*#NetworkPhoneScale#),(2*#NetworkPhoneScale#)
UpdateDivider=-1
AntiAlias=1

[MeterConnectionTx]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#NetworkPCX#+#NetworkPCW#/2+20*#Scale#)
Y=(#NetworkPCY#+90*#Scale#)
W=(#NetworkPCW#/2-21*#Scale#)
StringAlign=Left
FontColor=#NetworkOutColor#
Text=--

[MeterConnectionRule]
Meter=Shape
MeterStyle=StyleRule
Y=#NetworkLower#

; The bar below the boxes: "Signal" on Wi-Fi, "Link use" on any other connection.
[MeterConnectionSignalLabel]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=#ContentX#
Y=(#NetworkLower#+6*#Scale#)
W=(80*#Scale#)
H=(18*#Scale#)
Text=Signal

[MeterConnectionSignal]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel | StyleConnectionValue
X=(#ContentX#+#ContentWidth#)
Y=(#NetworkLower#+6*#Scale#)
W=(#ContentWidth#-84*#Scale#)
Text=--

[MeterConnectionSignalBar]
Meter=Shape
Group=ParallaxIdleFreeze
X=#ContentX#
Y=(#NetworkLower#+26*#Scale#)
W=#ContentWidth#
H=#DataBarThicknessPx#
Shape=Rectangle 0,0,#ContentWidth#,#DataBarThicknessPx# | Fill Color #TrackColor# | StrokeWidth 0
; Connection.lua's !SetOption of Shape2 forces a one-shot re-read when the
; fill changes; otherwise the shapes are not rebuilt every second.
Shape2=Line 0,0,0,0 | StrokeWidth 0

; A whole IPv6 address, shown over the Public IP and Provider rows while the
; pointer is on the shortened one (Outside.lua).
[MeterConnectionPublicIPFull]
Meter=String
Group=ParallaxIdleFreeze
MeterStyle=StyleLabel
X=(#NetworkLeftX#)
Y=(#Inset#+50*#Scale#)
W=(#NetworkLeftW#)
H=(36*#Scale#)
SolidColor=#BackgroundColor#
ClipString=2
Hidden=1
MouseLeaveAction=[!HideMeter MeterConnectionPublicIPFull][!Redraw]
