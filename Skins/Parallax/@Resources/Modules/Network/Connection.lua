-- Connection presentation only: native measures own every reported value.
local Core, Connection, config, cache
local ticks, bankDivider, wifiDivider, identity, lastResult
-- What the panel remembers between samples (ConnectionCore.panel), and the
-- latest samples, so the netsh answer can redraw without re-reading.
local memory, latest
-- Band comes from one hidden `netsh wlan show interfaces` run per Wi-Fi
-- connection (SSID + protocol), never a timer. memory.bandText: nil = running,
-- false = unavailable, string = the band and channel.
local bandKey, bandSsid
-- The same query runs once more when Wi-Fi is lost, to tell a radio that is off.
local radioAsked, shownIcon
-- One netsh run at a time, tagged with what it was asked for: RunCommand
-- ignores Run while it is running, and an answer that arrives after the
-- connection changed is dropped. `want` numbers each new question.
local want, bandWant, radioWant, due, inflight
local glyphs = {['wifi'] = 'Wifi', ['wifi-zero'] = 'WifiZero', ['wifi-low'] = 'WifiLow', ['wifi-high'] = 'WifiHigh',
    ['wifi-off'] = 'WifiOff', ['wifi-cog'] = 'WifiCog', ['ethernet-port'] = 'EthernetPort', ['network'] = 'Network'}
local wifiNames = {'SSID', 'Quality', 'PHY', 'Rx', 'Tx'}

local function variable(key, default) return SKIN:GetVariable(key, default) end

local function read(name, stringValue)
    local measure = SKIN:GetMeasure(name)
    if not measure then return stringValue and '' or nil end
    return stringValue and measure:GetStringValue() or measure:GetValue()
end

local function value(suffix, stringValue) return read('MeasureConnection' .. suffix, stringValue) end

local function option(suffix, key, content)
    content = tostring(content)
    local id = suffix .. ':' .. key
    if cache[id] ~= content then
        SKIN:Bang('!SetOption', 'MeterConnection' .. suffix, key, content)
        cache[id] = content
    end
end

local function text(suffix, content) option(suffix, 'Text', Core.safe(content)) end
local function color(suffix, key) option(suffix, 'FontColor', variable(key, '175,175,175')) end

-- A whole number of skin ticks between updates of a native measure bank.
local function divider(key)
    local n = SELF:GetNumberOption(key, 1)
    if n ~= n or n < 1 or n > 3600 then return 1 end
    return math.floor(n)
end

local function askFor(kind)
    if not SKIN:GetMeasure('MeasureConnectionBandRun') then return nil end
    want = want + 1
    due[kind] = want
    return want
end

-- The netsh run times out after 5 s; a tag older than 10 ticks is given up.
local function launch()
    if inflight and ticks - inflight.tick <= 10 then return end
    local kind = due.band and 'band' or due.radio and 'radio'
    if not kind then inflight = nil; return end
    inflight = {kind = kind, want = due[kind], tick = ticks}
    due[kind] = nil
    SKIN:Bang('!CommandMeasure', 'MeasureConnectionBandRun', 'Run')
end

-- Launch the band query when a Wi-Fi connection (SSID + protocol) appears or
-- changes. True when the text the panel shows for the band changed with it.
local function updateBand(view)
    if not view.wifiConnected then
        bandKey, bandSsid, memory.bandText = nil, nil, nil
        bandWant, due.band = nil, nil
        return false
    end
    local key = view.ssid .. '|' .. tostring(latest.wifi.phy)
    if key == bandKey then return false end
    bandKey, bandSsid, memory.bandText = key, view.ssid, nil
    bandWant = askFor('band')
    if not bandWant then memory.bandText = false end
    return true
end

local function showIcon(icon)
    local glyph = 'MeterConnectionGlyph' .. (glyphs[icon] or 'Network')
    if glyph == shownIcon then return end
    if shownIcon then SKIN:Bang('!HideMeter', shownIcon) end
    SKIN:Bang('!ShowMeter', glyph)
    shownIcon = glyph
end

-- Once per loss of Wi-Fi: joining or a working connection arms it again.
local function updateRadio(view)
    if view.active or view.line2 == 'Pending' then
        radioAsked, memory.radioOff = false, nil
        radioWant, due.radio = nil, nil
    elseif not radioAsked and view.barLabel == 'Signal' and (view.line2 == 'Not connected' or view.line2 == 'Turned off') then
        radioWant = askFor('radio')
        radioAsked = radioWant ~= nil
    end
end

local function render()
    local view = Connection.panel(Core, latest.adapter, latest.wifi, config, memory)
    if updateBand(view) then view = Connection.panel(Core, latest.adapter, latest.wifi, config, memory) end
    if view.active then memory.lastWiFi = view.active == 'wifi' end
    updateRadio(view)
    launch()
    showIcon(view.icon)
    for _, suffix in ipairs({'Line1', 'Line2', 'Name', 'Internet', 'Gateway', 'DNS', 'IP', 'MAC'}) do
        text(suffix, view[suffix:lower()])
    end
    text('Rx', view.receiveLink)
    text('Tx', view.transmitLink)
    text('SignalLabel', view.barLabel)
    text('Signal', view.barText)
    color('Signal', view.barColor)
    -- Only a percentage fits the header's corner.
    text('HeaderSignal', view.barText:match('^%d+%%$') and view.barText or '--')
    color('HeaderSignal', view.barColor)
    local width, height = SELF:GetNumberOption('SignalWidth', 188), SELF:GetNumberOption('SignalHeight', 3)
    option('SignalBar', 'Shape2', view.barPercent ~= nil
        and ('Rectangle 0,0,' .. string.format('%.3f', width * view.barPercent / 100) .. ',' .. tostring(height)
            .. ' | Fill Color ' .. variable(view.barColor, '137,190,250') .. ' | StrokeWidth 0')
        or 'Line 0,0,0,0 | StrokeWidth 0')
    lastResult = view.barPercent ~= nil and 1 or 0
    return lastResult
end

-- RunCommand FinishAction: the output is cached on the measure.
function ApplyBand()
    local asked = inflight
    if not asked then return end
    inflight = nil
    local output = read('MeasureConnectionBandRun', true)
    if asked.kind == 'radio' then
        if asked.want == radioWant then memory.radioOff = Connection.radioOff(output, latest.adapter.alias) end
        render()
        return
    end
    if asked.want ~= bandWant then render(); return end
    local band, channel = Connection.parseBand(Core, output, bandSsid)
    -- "2.4 GHz (9)"; Windows builds without a Band line still report the channel.
    memory.bandText = band and (band .. (channel and (' (' .. channel .. ')') or ''))
        or channel and ('Channel ' .. channel) or false
    render()
end

function Initialize()
    Core = dofile(SELF:GetOption('CoreFile'))
    Connection = dofile(SELF:GetOption('ConnectionCoreFile'))
    config = Connection.configureWifi(variable('NetworkWiFiEnabled', '1'), variable('NetworkWiFiInterface', '0'))
    cache = {}
    memory = {levels = variable('NetworkWiFiLevelIcon', '1') ~= '0'}
    latest = nil
    -- The SysInfo connection bank and the enabled Wi-Fi measures update on
    -- the first tick, then every BankDivider / WiFiDivider ticks; this
    -- controller runs every tick from the first.
    ticks, bankDivider, wifiDivider = -1, divider('BankDivider'), divider('WiFiDivider')
    identity, lastResult = nil, nil
    bandKey, bandSsid = nil, nil
    radioAsked, shownIcon = false, nil
    want, bandWant, radioWant, due, inflight = 0, nil, nil, {}, nil
    for _, suffix in ipairs(wifiNames) do
        local measure = 'MeasureConnectionWiFi' .. suffix
        SKIN:Bang('!SetOption', measure, 'WiFiIntfID', tostring(config.index))
        SKIN:Bang('!SetOption', measure, 'Disabled', config.enabled and '0' or '1')
        SKIN:Bang(config.enabled and '!EnableMeasure' or '!DisableMeasure', measure)
    end
end

function Update()
    ticks = ticks + 1
    local bankTick = ticks % bankDivider == 0
    -- Every value this section shows comes from the connection bank or the
    -- Wi-Fi measures. On a tick where neither updated, the view cannot have
    -- changed: keep it, and the measure value, instead of re-deriving both.
    -- Link use follows on the same ticks.
    if lastResult ~= nil and not bankTick and not (config.enabled and ticks % wifiDivider == 0) then
        return lastResult
    end
    if not identity or bankTick then
        -- Adapter identity comes from Network's per-second traffic bank, which
        -- uses the same selector. Sample it only on this bank's ticks so the
        -- identity, addresses and link rates shown together are one snapshot,
        -- as when the bank kept its own copies of these five measures.
        identity = {
            alias = read('MeasureNetworkAlias', true), description = read('MeasureNetworkDescription', true),
            guid = read('MeasureNetworkGuid', true), status = read('MeasureNetworkStatus'),
            state = read('MeasureNetworkState')
        }
    end
    -- The native rates mean something only once Network's controller accepts them.
    local sampled = read('MeasureNetworkController') == 1
    latest = {
        adapter = {
            selector = variable('NetworkInterface', 'Best'), alias = identity.alias,
            description = identity.description, guid = identity.guid,
            status = identity.status, state = identity.state, type = value('Type'),
            ip = value('IP', true), netmask = value('Mask', true), gateway = value('Gateway', true),
            mac = value('MAC', true), dns = value('DNS', true), internet = value('Internet'),
            receiveSpeed = value('RxLink'), transmitSpeed = value('TxLink'),
            inbound = sampled and read('MeasureNetworkIn') or nil,
            outbound = sampled and read('MeasureNetworkOut') or nil
        },
        wifi = {ssid = value('WiFiSSID', true), quality = value('WiFiQuality'),
            phy = value('WiFiPHY', true), receiveRate = value('WiFiRx'), transmitRate = value('WiFiTx')}
    }
    return render()
end
