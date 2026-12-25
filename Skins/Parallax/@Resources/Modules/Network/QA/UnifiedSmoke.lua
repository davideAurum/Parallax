-- Appended only to isolated copies of the actual combined Network entrypoint.
local ticks, probeError = 0
local reported = false
-- Speed cases: the window height and row text before, during and after a recording.
local heights, record = {}, {}
local probes, names = {}, {}
local fontOptions={FontFace='Arial',FontSize='10',FontWeight='400',StringStyle='Normal',StringCase='None',CharacterSpacing='0'}
local function meter(name)
    local target=assert(SKIN:GetMeter(name),'Missing meter '..name);names[target]=name;return target
end
local function n(suffix) return meter('MeterNetwork'..suffix) end
local function c(suffix) return meter('MeterConnection'..suffix) end
local function formula(value)
    return assert(SKIN:ParseFormula('('..SKIN:ReplaceVariables(value)..')'),'Invalid formula: '..value)
end
local function variable(key) return formula(SKIN:GetVariable(key)) end
local function option(target,key) return formula(target:GetOption(key)) end
local function same(actual,expected,message,tolerance)
    assert(math.abs(actual-expected)<(tolerance or 0.001),message..': '..actual..' versus '..expected)
end
local function prepareGlyphs()
    for index=1,SELF:GetNumberOption('GlyphCount') do
        local target=meter(SELF:GetOption('GlyphTarget'..index));local probe=meter('MeterUnifiedGlyph'..index)
        probes[#probes+1]={target=target,probe=probe,width=SELF:GetNumberOption('GlyphWidth'..index)==1,
            live=SELF:GetNumberOption('GlyphLive'..index)==1}
        for key,default in pairs(fontOptions) do SKIN:Bang('!SetOption',names[probe],key,target:GetOption(key,default)) end
    end
end
local function updateLiveGlyphs()
    for _,spec in ipairs(probes) do if spec.live then SKIN:Bang('!SetOption',names[spec.probe],'Text',spec.target:GetOption('Text')) end end
end
local function glyphChecks()
    assert(not probeError,probeError)
    local failures={}
    for _,spec in ipairs(probes) do
        local probe,target=spec.probe,spec.target
        for key,default in pairs(fontOptions) do assert(probe:GetOption(key,default)==target:GetOption(key,default),'Probe font mismatch '..key) end
        assert(probe:GetOption('W','')=='' and probe:GetOption('H','')=='' and probe:GetOption('ClipString')=='0','Probe must have intrinsic bounds')
        probe:Show();local w,h=probe:GetW(),probe:GetH();probe:Hide()
        local pad={}
        for token in target:GetOption('Padding','0,0,0,0'):gmatch('[^,]+') do pad[#pad+1]=math.floor(formula(token)) end
        local aw,ah=target:GetW()-pad[1]-pad[3],target:GetH()-pad[2]-pad[4]
        -- A blank line (SSID/radio without a Wi-Fi connection) legitimately has no glyphs.
        local blank=probe:GetOption('Text')==''
        if (not blank and (w<=0 or h<=0)) or (spec.width and w>aw) or h>ah then
            failures[#failures+1]=string.format('%s:%s=%dx%d/%dx%d',names[target],probe:GetOption('Text'),w,h,aw,ah)
        end
        spec.glyphHeight=h
    end
    assert(#failures==0,'Native glyph fit failed: '..table.concat(failures,'; '))
    return #probes
end
local function bounds(target,w,h)
    local x,y,mw,mh=target:GetX(false),target:GetY(false),target:GetW(),target:GetH()
    assert(x>=0 and y>=0 and x+mw<=w and y+mh<=h,string.format('%s escapes native window: %g,%g %gx%g / %gx%g',names[target],x,y,mw,mh,w,h))
end
local function before(a,b)
    assert(a:GetY(false)+a:GetH()<=b:GetY(false),names[a]..' overlaps '..names[b])
end
local function rectangle(shape)
    local fields=assert(shape:match('^Rectangle%s+([^|]+)'),'Expected rectangular bar')
    local parts,depth,first={},0,1
    for index=1,#fields do
        local char=fields:sub(index,index)
        if char=='(' then depth=depth+1 elseif char==')' then depth=depth-1 end
        assert(depth>=0,'Unbalanced rectangle formula')
        if char==',' and depth==0 then parts[#parts+1]=fields:sub(first,index-1);first=index+1 end
    end
    assert(depth==0,'Unbalanced rectangle formula');parts[#parts+1]=fields:sub(first)
    local result={}
    for _,part in ipairs(parts) do result[#result+1]=formula(part:match('^%s*(.-)%s*$')) end
    assert(#result==4 and result[1]==0 and result[2]==0,'Unexpected bar origin')
    return result[3],result[4]
end
local function role(target,size,color)
    same(option(target,'FontSize'),variable(size)*variable('Scale'),names[target]..' font role')
    if color then assert(target:GetOption('FontColor')==SKIN:GetVariable(color),names[target]..' color role') end
end
local function header()
    local scale,center=variable('Scale'),variable('TitleRowCenterY')
    local icon,title,gear,value=n('Icon'),n('Title'),n('Options'),c('HeaderSignal')
    for _,target in ipairs({title}) do
        assert(target:GetOption('StringAlign'):lower()=='leftcenter','Header does not use center anchor')
        same(option(target,'Y'),center,'Shared title center')
        assert(math.abs(target:GetY(false)+target:GetH()/2-center)<=1,'Native header center differs')
    end
    -- The gear starts hidden (shown on hover), so read its geometry from its options, not the drawn meter.
    same(option(gear,'Y')+option(gear,'H')/2,center,'Gear center differs from title row',0.001)
    same(option(gear,'W'),18*scale,'Gear width');same(option(gear,'H'),18*scale,'Gear height')
    same(option(gear,'X')+option(gear,'W'),variable('ContentX')+variable('ContentWidth'),'Gear sits in the right corner')
    assert(gear:GetOption('LeftMouseUpAction'):find('Parallax\\Network\\Settings',1,true),'Gear does not open Network settings')
    local iconScale=variable('TitleIconScale');same(iconScale,variable('TitleFontSize')*scale/10,'Shared icon scale')
    same(option(icon,'W'),14*iconScale,'Icon width');same(option(icon,'H'),14*iconScale,'Icon height')
    assert(math.abs(icon:GetY(false)+icon:GetH()/2-center)<=1,'Icon center differs')
    same(option(title,'X'),option(icon,'X')+14*iconScale+variable('TitleIconGap'),'Title/icon gap')
    assert(icon:GetX(false)+icon:GetW()<=title:GetX(false),'Icon overlaps title')
    -- The signal value takes the gear's spot while the pointer is off the skin: same right edge, same row.
    assert(title:GetX(false)+title:GetW()<=value:GetX(false)+1,'Title overlaps the signal value')
    assert(title:GetX(false)+title:GetW()<=option(gear,'X')+1,'Title overlaps gear')
    assert(value:GetOption('StringAlign'):lower()=='rightcenter','Signal value is not right aligned')
    same(value:GetX(false)+value:GetW(),variable('ContentX')+variable('ContentWidth'),'Signal value right edge',1.5)
    assert(math.abs(value:GetY(false)+value:GetH()/2-center)<=1,'Signal value center differs from title row')
    assert(gear:GetOption('Hidden')=='1' and value:GetOption('Hidden','0')=='0','Gear must start hidden and the signal value shown')
    before(value,c('Identity'));assert(option(gear,'Y')+option(gear,'H')<=c('Identity'):GetY(false),'Gear overlaps identity panel')
    for _,spec in ipairs(probes) do
        if names[spec.target]=='MeterNetworkTitle' then assert(center+math.ceil(spec.glyphHeight/2)<=c('Identity'):GetY(false)+1,'Title glyphs collide with identity panel') end
    end
    for index=1,7 do
        local shape=icon:GetOption(index==1 and 'Shape' or 'Shape'..index)
        local fields=assert(shape:match('^[^ ]+ (.-) |'),'Missing icon geometry');local count=0
        for token in fields:gmatch('[^,]+') do local value=formula(token);assert(value>=0 and value<=14*iconScale,'Icon primitive exceeds canvas');count=count+1 end
        assert(count==4,'Unexpected icon primitive')
        if index>=2 and index<=5 then same(formula(assert(shape:match('StrokeWidth%s+(.+)$'))),iconScale,'Icon stroke scale') end
    end
end
local function layout()
    local scale,cw,columns=variable('Scale'),variable('ColumnWidth'),1+variable('NetworkTwo')
    same(scale,SELF:GetNumberOption('ExpectedScale'),'Fixture scale');same(cw,SELF:GetNumberOption('ExpectedWidth'),'Fixture column width')
    same(columns,SELF:GetNumberOption('ExpectedColumns'),'Unified columns')
    local thickness=variable('DataBarThickness');same(thickness,SELF:GetNumberOption('ExpectedThickness'),'Fixture bar thickness')
    local bar=math.max(1,math.floor(thickness*scale+0.5));same(variable('DataBarThicknessPx'),bar,'Rounded shared bar thickness')
    assert(variable('PanelHeight')==236 and variable('NetworkConnectionHeight')==999,'Saved height fixtures changed')
    assert(variable('NetworkConnectionColumns')~=columns,'Legacy width must differ from unified width')
    -- Two columns put the this-PC section beside the network section, 122 px higher.
    local up=(columns-1)*122
    local panelPx=math.max(math.floor(236*scale+0.5),math.floor((402-up)*scale+0.5)+bar)
    same(variable('PanelHeightPx'),panelPx,'Combined content minimum ignores retired Connection height')
    local gap=2*math.floor(variable('Gutter')*scale/2+0.5)
    local expectedW=columns*(math.floor(cw*scale+0.5)+gap);local expectedH=panelPx+gap
    assert(SKIN:GetW()==expectedW and SKIN:GetH()==expectedH,'Combined native dimensions differ')
    for index=1,SELF:GetNumberOption('MeterCount') do bounds(meter(SELF:GetOption('MeterName'..index)),expectedW,expectedH) end
    for _,name in ipairs({'MeterConnectionBounds','MeterConnectionPanel','MeterConnectionTitle','MeterConnectionIcon','MeterConnectionWidth','MeterConnectionAdapter','MeterConnectionDescription','MeterConnectionWiFi','MeterNetworkAdapter'}) do
        assert(not SKIN:GetMeter(name),'Combined monitor retains duplicate UI '..name)
    end
    local maximum=SELF:GetOption('Typography')=='maximum'
    assert(variable('TitleFontSize')==(maximum and 12 or 10) and variable('FontSize')==(maximum and 10 or 9)
        and variable('HeaderFontSize')==(maximum and 10 or 8),'Fixture typography differs')
    local glyphs=glyphChecks();header()
    role(n('Title'),'TitleFontSize','TitleTextColor');role(c('HeaderSignal'),'FontSize')
    for _,direction in ipairs({'In','Out'}) do
        role(n(direction..'Rate'),'FontSize',direction=='In' and 'NetworkInColor' or 'NetworkOutColor')
    end
    local rows={'Internet','PublicIP','Provider','Ping','Gateway','DNS'}
    local pcRows={'Line1','Line2','Name','IP','MAC','Rx'}
    for _,suffix in ipairs(rows) do role(c(suffix..'Label'),'FontSize','TextColor');role(c(suffix),'FontSize','TextColor') end
    for _,suffix in ipairs({'IPLabel','IP','MACLabel','MAC','Name','SignalLabel'}) do role(c(suffix),'FontSize','TextColor') end
    for _,suffix in ipairs({'Line1','Line2'}) do role(c(suffix),'FontSize','AccentColor') end
    role(c('Rx'),'FontSize','NetworkInColor');role(c('Tx'),'FontSize','NetworkOutColor');role(c('Signal'),'FontSize')
    -- Every row of the box is filled, in every connection state.
    for _,suffix in ipairs({'Internet','PublicIP','Provider','Ping','Gateway','DNS','Line1','Line2','Name','IP','MAC','Rx','Tx'}) do
        assert(c(suffix):GetOption('Text')~='',suffix..' row is blank')
    end
    local identity,pcBox,sectionRule=c('Identity'),c('PCBox'),c('SectionRule')
    if columns==1 then
        same(option(sectionRule,'Hidden'),0,'Sections need their rule at one column')
        assert(identity:GetY(false)+identity:GetH()<sectionRule:GetY(false) and sectionRule:GetY(false)<pcBox:GetY(false),'Rule is not between the sections')
    else
        assert(identity:GetX(false)+identity:GetW()<pcBox:GetX(false),'Section boxes touch')
        same(identity:GetY(false),pcBox:GetY(false),'Section boxes share a top',1);same(option(sectionRule,'Hidden'),1,'No rule between columns')
    end
    if columns==2 then
        local middle=variable('ContentX')+variable('ContentWidth')/2
        for index=1,6 do
            for _,suffix in ipairs({rows[index],rows[index]..'Label'}) do local t=SKIN:GetMeter('MeterConnection'..suffix) if t then assert(t:GetX(false)+t:GetW()<=middle+1,suffix..' leaves the left half') end end
            local t=c(pcRows[index]);assert(t:GetX(false)>=middle-1,pcRows[index]..' leaves the right half')
        end
    end
    for index=1,6 do
        for _,spec in ipairs({{rows[index],32,identity},{pcRows[index],154-up,pcBox}}) do
            local target=c(spec[1])
            same(option(target,'Y'),variable('Inset')+(spec[2]+(index-1)*18)*scale,spec[1]..' row Y')
            local box=spec[3]
            assert(target:GetY(false)>=box:GetY(false) and target:GetY(false)+target:GetH()<=box:GetY(false)+box:GetH()+1,spec[1]..' escapes its section')
        end
    end
    for suffix,y in pairs({Identity=30,SectionRule=146,PCBox=152-up,Rule=268-up,SignalLabel=274-up,Signal=274-up,SignalBar=294-up}) do
        same(option(c(suffix),'Y'),variable('Inset')+y*scale,'Connection '..suffix..' Y')
    end
    for suffix,y in pairs({TrafficRule=338,InRate=298,OutRate=298,InCaret=302,OutCaret=302,
        SpeedHit=316,SpeedLabel=316,SpeedValue=316,Grid=344,InGraph=344,OutGraph=344}) do
        same(option(n(suffix),'Y'),variable('Inset')+(y-up)*scale+bar,'Traffic '..suffix..' Y')
    end
    -- Link capacity shares one panel line: receive icon, RX value, transmit icon, TX value, left to right.
    for _,pair in ipairs({{'RxIcon','Rx'},{'Rx','TxIcon'},{'TxIcon','Tx'}}) do
        assert(c(pair[1]):GetX(false)+c(pair[1]):GetW()<=c(pair[2]):GetX(false)+1,pair[1]..' overlaps '..pair[2])
    end
    same(c('Rx'):GetY(false),c('Tx'):GetY(false),'RX and TX share a line',1)
    for _,suffix in ipairs({'RxIcon','TxIcon'}) do same(c(suffix):GetY(false)+c(suffix):GetH()/2,c('Rx'):GetY(false)+c('Rx'):GetH()/2,suffix..' is centered on its line',1.5);same(c(suffix):GetW(),14*scale,suffix..' width',1) end
    for _,suffix in ipairs({'Internet','PublicIP','Provider','Ping','Gateway','DNS','IP','MAC','Signal'}) do
        local label,value=c(suffix=='Signal' and 'SignalLabel' or suffix..'Label'),c(suffix)
        assert(label:GetX(false)+label:GetW()<=value:GetX(false),suffix..' label overlaps value')
    end
    before(c('Signal'),c('SignalBar'))
    local connController=assert(SKIN:GetMeasure('MeasureConnectionController'))
    local track=c('SignalBar');local trackW,trackH=rectangle(track:GetOption('Shape'))
    same(trackW,variable('ContentWidth'),'Painted signal width');same(trackH,bar,'Painted signal height')
    same(option(track,'H'),bar,'Native bar H option');assert(track:GetH()==bar and bar>=1,'Native bar must have visible whole-pixel height')
    same(connController:GetNumberOption('SignalHeight'),bar,'Controller signal height');same(connController:GetNumberOption('SignalWidth'),trackW,'Controller signal width')
    assert(n('TrafficRule'):GetY(false)-track:GetY(false)-bar>0,'Painted signal touches the traffic divider')
    local signal=c('Signal'):GetOption('Text');local known=signal:match('^%d+%%$')~=nil
    assert(known==(connController:GetValue()==1),'Signal text and known state differ')
    if known then
        local fillW,fillH=rectangle(track:GetOption('Shape2'))
        assert(fillW>=0 and fillW<=trackW+0.001,'Measured fill escapes track');same(fillH,bar,'Measured signal fill height')
    else assert(track:GetOption('Shape2')=='Line 0,0,0,0 | StrokeWidth 0','Unknown signal has fabricated fill') end
    for _,spec in ipairs({{c('Rule'),c('Tx'),c('SignalLabel')},{n('TrafficRule'),n('InRate'),n('Grid')}}) do
        local rule,previous,following=spec[1],spec[2],spec[3]
        local stroke=formula(assert(rule:GetOption('Shape'):match('StrokeWidth%s+([^|]+)')))
        same(stroke,variable('DividerThickness')*scale,'Section divider thickness')
        assert(rule:GetOption('Shape'):find('Stroke Color '..SKIN:GetVariable('DividerColor'),1,true),'Section divider color differs')
        assert(previous:GetY(false)+previous:GetH()<=rule:GetY(false)-stroke/2,'Previous content overlaps painted divider')
        assert(rule:GetY(false)+stroke/2<following:GetY(false),'Painted divider touches following content')
    end
    for _,pair in ipairs({{'InRate','Grid'},{'OutRate','Grid'}}) do before(n(pair[1]),n(pair[2])) end
    -- Live readouts share one row under the signal bar: caret, IN rate, caret, OUT rate, left to right.
    same(n('InRate'):GetY(false),n('OutRate'):GetY(false),'IN and OUT readouts share a row',1)
    -- A caret's ink ends 7 logical px into its 10-px glyph box (as on the Disk meter).
    for _,pair in ipairs({{'InCaret','InRate'},{'InRate','OutCaret'},{'OutCaret','OutRate'}}) do
        local ink=pair[1]:match('Caret$') and 7*scale or n(pair[1]):GetW()
        assert(n(pair[1]):GetX(false)+ink<=n(pair[2]):GetX(false)+(pair[2]:match('Caret$') and 1*scale or 0)+1,pair[1]..' overlaps '..pair[2])
    end
    assert(n('OutRate'):GetX(false)+n('OutRate'):GetW()<=variable('ContentX')+variable('ContentWidth')+1,'OUT readout escapes the content width')
    before(c('SignalBar'),n('InRate'))
    before(n('InRate'),n('SpeedValue'));before(n('SpeedValue'),n('TrafficRule'))
    role(n('SpeedLabel'),'FontSize','TextColor');role(n('SpeedValue'),'FontSize','TextColor')
    assert(n('SpeedLabel'):GetX(false)+n('SpeedLabel'):GetW()<=n('SpeedValue'):GetX(false)+1,'Speed label overlaps value')
    local innerBottom=variable('Inset')+panelPx-variable('BorderThickness')*scale
    assert(n('Grid'):GetY(false)+n('Grid'):GetH()<=innerBottom,'Graph enters inside panel border')
    return glyphs,expectedW,expectedH,bar
end
local function providers()
    local controller=assert(SKIN:GetMeasure('MeasureNetworkController'));local conn=assert(SKIN:GetMeasure('MeasureConnectionController'))
    assert(controller:GetNumberOption('UpdateDivider')==1 and conn:GetNumberOption('UpdateDivider')==1,'Controller cadence changed')
    for _,suffix in ipairs({'Alias','Description','Guid','Status','State','In','Out'}) do
        local measure=assert(SKIN:GetMeasure('MeasureNetwork'..suffix),'Missing traffic measure')
        assert(measure:GetNumberOption('UpdateDivider')==1 and measure:GetNumberOption('DynamicVariables')==1,'Traffic measure cadence/selector changed')
    end
    -- Identity is shared with the traffic bank above; the controller samples it on these bank ticks.
    for _,suffix in ipairs({'Alias','Description','Guid','Status','State'}) do
        assert(SKIN:GetMeasure('MeasureConnection'..suffix)==nil,'Duplicated connection identity measure returned')
    end
    for _,suffix in ipairs({'Type','IP','Mask','Gateway','MAC','DNS','Internet','RxLink','TxLink'}) do
        local measure=assert(SKIN:GetMeasure('MeasureConnection'..suffix),'Missing connection measure')
        assert(measure:GetNumberOption('UpdateDivider')==2,'Connection metadata cadence changed')
        assert(conn:GetNumberOption('BankDivider')==2,'Controller bank divider differs from the connection bank')
        assert(measure:GetNumberOption('DynamicVariables')==1 and measure:GetOption('SysInfoData')==SKIN:GetVariable('NetworkInterface'),'Connection selector differs')
    end
    local kind=SELF:GetOption('CaseKind');local disabled=kind=='wifi-off' or kind=='invalid-wifi'
    for _,suffix in ipairs({'SSID','Quality','PHY','Rx','Tx'}) do
        local measure=assert(SKIN:GetMeasure('MeasureConnectionWiFi'..suffix))
        assert(measure:GetNumberOption('UpdateDivider')==5 and measure:GetNumberOption('DynamicVariables')==1,'Wi-Fi cadence changed')
        assert(conn:GetNumberOption('WiFiDivider')==5,'Controller Wi-Fi divider differs from the Wi-Fi measures')
        assert(measure:GetOption('Group')=='ConnectionWiFi|ParallaxIdlePause','Wi-Fi group differs')
        local index=measure:GetNumberOption('WiFiIntfID');assert(index>=0 and index<=63 and index==math.floor(index),'Unsafe Wi-Fi index')
        if disabled then assert(measure:GetNumberOption('Disabled')==1 and index==0,'Invalid/off Wi-Fi was queried') end
    end
    assert(c('Line1'):GetOption('Text')~='Resolving adapter...' and c('Name'):GetOption('Text')~='Adapter information','A controller did not render')
    for _,direction in ipairs({'In','Out'}) do
        local graph,grid=n(direction..'Graph'),n('Grid')
        same(controller:GetNumberOption('GraphHeight'),variable('NetworkGraphHeight')*variable('Scale'),'Controller graph height')
        same(graph:GetH(),controller:GetNumberOption('GraphHeight'),'Native graph height',1)
        same(graph:GetW(),controller:GetNumberOption('GraphWidth'),'Native graph width',1)
        assert(graph:GetX(false)==grid:GetX(false) and graph:GetY(false)==grid:GetY(false) and graph:GetW()==grid:GetW() and graph:GetH()==grid:GetH(),'History path and grid bounds differ')
        for xs,ys in graph:GetOption('History'):gmatch('([%d%.]+),([%d%.]+)') do
            local x,y=tonumber(xs),tonumber(ys);assert(x>=0 and y>=0 and x<=graph:GetW() and y<=graph:GetH(),'Live history escapes graph')
        end
    end
    -- No sample counter is printed any more: 2 means a drawn path (two or more samples), 1 one reading, 0 none.
    local count=n('InGraph'):GetOption('Shape2'):match('^Path History') and 2 or (n('InRate'):GetOption('Text')~='--' and 1 or 0)
    assert(count and count>=0 and count<=60,'Invalid live history count')
    if kind=='invalid-nic' then
        assert(controller:GetValue()==0 and count==0,'Invalid adapter fabricated traffic/history')
        assert(n('InRate'):GetOption('Text')=='--' and n('OutRate'):GetOption('Text')=='--','Invalid NIC exposes rates')
        for _,suffix in ipairs({'IP','Gateway','DNS','MAC','Internet','Rx','Tx'}) do assert(c(suffix):GetOption('Text')=='--','Invalid NIC exposes fallback '..suffix) end
    elseif controller:GetValue()==1 then
        assert(count>=1 and n('InRate'):GetOption('Text')~='--' and n('OutRate'):GetOption('Text')~='--','Valid traffic lacks readings/history')
    end
    for _,direction in ipairs({'In','Out'}) do
        local shape=n(direction..'Graph'):GetOption('Shape2')
        if count>1 then assert(shape:match('^Path History'),'Multiple samples lack graph path')
        else assert(shape=='Line 1,1,1,1 | StrokeWidth 0','Missing/singleton history fabricated a segment') end
    end
    if disabled then assert(not c('Signal'):GetOption('Text'):match('%d'),'Unavailable Wi-Fi invents numeric signal') end
    if kind=='wifi-off' then assert(c('Line1'):GetOption('Text')=='Wi-Fi' and c('Line2'):GetOption('Text')=='Details off','Wi-Fi off state differs') end
    if kind=='invalid-wifi' then assert(c('Line2'):GetOption('Text')=='Check Wi-Fi settings','Malformed Wi-Fi state missing') end
    local simulated={['sim-wifi']={'Synthetic WLAN','Wi-Fi 6 | ','Signal','87%'},['sim-ethernet']={'Ethernet','Wired','Link use','3%'},['sim-lookups']={'Ethernet','Wired','Link use','3%'},
        ['sim-speed-testing']={'Ethernet','Wired','Link use','3%'},['sim-speed-done']={'Ethernet','Wired','Link use','3%'},
        ['sim-other']={'Other connection','Work VPN','Link use','3%'},['sim-disconnected']={'Not connected','--','Link use','--'},
        ['sim-wifi-down']={'Wi-Fi','Not connected','Signal','--'},['sim-wifi-weak']={'Synthetic WLAN','Wi-Fi 6 | ','Signal','40%'},
        ['sim-wifi-joining']={'Synthetic WLAN','Pending','Signal','--'},['sim-radio-off']={'Wi-Fi','Turned off','Signal','--'},
        ['sim-queries-off']={'Wi-Fi','Details off','Signal','--'}}
    local expected=simulated[kind]
    if expected then
        for index,suffix in ipairs({'Line1','Line2','SignalLabel','Signal'}) do
            local shown=c(suffix):GetOption('Text')
            assert(shown:sub(1,#expected[index])==expected[index],'Simulated '..suffix..' differs: '..shown)
        end
        local up=not (kind:match('down$') or kind=='sim-disconnected' or kind=='sim-wifi-joining' or kind=='sim-radio-off')
        assert((c('IP'):GetOption('Text')=='192.0.2.2/24')==up and (controller:GetValue()==1)==up,'Simulated addresses or traffic differ: '..c('IP'):GetOption('Text')..' / '..controller:GetValue()..' / '..c('Signal'):GetOption('Text'))
        assert(c('Internet'):GetOption('Text')==(up and 'Connected' or 'No internet'),'Simulated internet status differs')
        local outsideText=kind=='sim-lookups' and {PublicIP='2001:0db8:85a3:0000:0000:8a2e:0370:7334',Provider='Example Net',Ping='<1 ms'} or {PublicIP='Off',Provider='Off',Ping='Off'}
        for suffix,wanted in pairs(outsideText) do assert(c(suffix):GetOption('Text')==wanted,suffix..' differs: '..c(suffix):GetOption('Text')) end
    end
    if kind=='sim-lookups' then
        local whole=c('PublicIPFull'):GetOption('Text')
        assert((whole:gsub('\n',''))=='2001:0db8:85a3:0000:0000:8a2e:0370:7334','Whole address differs: '..whole)
        -- The narrow case is captured as it looks on hover; the other keeps the shortened row.
        if variable('Scale')<1 then SKIN:Bang('!ShowMeter','MeterConnectionPublicIPFull');SKIN:Bang('!Redraw') end
    end
    return controller:GetValue(),conn:GetValue(),count
end
local function rowText()
    return SKIN:GetMeter('MeterNetworkSpeedLabel'):GetOption('Text')..'; '..SKIN:GetMeter('MeterNetworkSpeedValue'):GetOption('Text')
end
local function toggle() SKIN:Bang('!CommandMeasure','MeasureNetworkController','SpeedRecord()') end
-- Records through the controller's own function (never the click, which opens a
-- browser). True once the case has reached the state it is named for: the
-- "testing" case stays in its window for its capture, the "done" case stops it.
local function speedState(case)
    if ticks==3 then record.idle=rowText();heights.idle=SKIN:GetH();toggle() end
    if ticks<8 then return false end
    if not record.testing and (rowText():match('Mbit/s$') or ticks>=20) then
        record.testing=rowText();heights.testing=SKIN:GetH()
        if case=='sim-speed-done' then toggle();record.done=rowText();heights.done=SKIN:GetH() end
    end
    return record.testing~=nil
end
local function speedChecks(case)
    local done=case=='sim-speed-done'
    assert(record.idle=='Speed test; Run in browser','Row before a test: '..tostring(record.idle))
    assert(record.testing=='Testing; 30.0 / 2.00 Mbit/s','Row during a test: '..tostring(record.testing))
    if done then assert(record.done=='Peak seen; 30.0 / 2.00 Mbit/s','Row after a test: '..tostring(record.done)) end
    assert(rowText()==(done and record.done or record.testing),'Row at report: '..rowText())
    assert(heights.idle==heights.testing and heights.testing==SKIN:GetH() and (not done or heights.done==SKIN:GetH()),
        string.format('Window height changed with the row: %s/%s/%s/%s',tostring(heights.idle),tostring(heights.testing),tostring(heights.done),tostring(SKIN:GetH())))
end
function Update()
    ticks=ticks+1
    if ticks==1 then local ok,err=pcall(prepareGlyphs);if not ok then probeError=tostring(err) end end
    local speedCase=SELF:GetOption('CaseKind'):match('^sim%-speed')
    local speedReady=not speedCase or speedState(SELF:GetOption('CaseKind'))
    if ticks==8 then local ok,err=pcall(updateLiveGlyphs);if not ok then probeError=tostring(err) end end
    if ticks<10 or reported or (not speedReady and ticks<25) then return 0 end
    -- A tick stalled by loading many panels restarts traffic sampling (two ticks, then the
    -- next connection bank tick), so give a live state until tick 25 to read its samples.
    local sampling=SKIN:GetMeter('MeterNetworkInRate'):GetOption('Text')=='--'
    local case=SELF:GetOption('CaseKind')
    -- The Link use bar reads those speeds up to one bank tick after they return.
    if (case=='sim-ethernet' or case=='sim-other' or case=='sim-lookups' or speedCase) and SKIN:GetMeter('MeterConnectionSignal'):GetOption('Text')=='--' then sampling=true end
    if sampling and ticks<25 and case~='invalid-nic' and not case:match('down$') and case~='sim-disconnected'
        and case~='sim-wifi-joining' and case~='sim-radio-off' then return 0 end
    reported=true
    local ok,result=pcall(function()
        local glyphs,w,h,bar=layout();local network,connection,count=providers()
        if speedCase then speedChecks(SELF:GetOption('CaseKind')) end
        return string.format('PASS combined width=%g scale=%g columns=%g bar=%g/%gpx size=%dx%d kind=%s controllers=%g/%g samples=%d signal=%s glyphs=%d',
            variable('ColumnWidth'),variable('Scale'),1+variable('NetworkTwo'),variable('DataBarThickness'),bar,w,h,SELF:GetOption('CaseKind'),network,connection,count,c('Signal'):GetOption('Text'),glyphs)
    end)
    local file=assert(io.open(SELF:GetOption('ResultFile'),'wb'));file:write(ok and result or 'FAIL '..tostring(result));file:close()
    return ok and 1 or -1
end
