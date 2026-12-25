-- Public IP, provider and ping rows. Loaded only while outside lookups are on
-- (Outside1.inc). The public address is asked once for each connection, never
-- on a timer, and nothing is stored.
local Core
local shown, candidate, stable, asked, inflight, ip, provider, ticks, replied

local function measure(name) return SKIN:GetMeasure(name) end

local function read(name, stringValue)
    local found = measure(name)
    if not found then return stringValue and '' or nil end
    return stringValue and found:GetStringValue() or found:GetValue()
end

local function option(suffix, key, content)
    local id = suffix .. ':' .. key
    if shown[id] ~= content then
        SKIN:Bang('!SetOption', 'MeterConnection' .. suffix, key, content)
        shown[id] = content
    end
end

-- A JSON string value. Rainmeter takes this script's text as ANSI, so an
-- escaped character above U+00FF becomes "?".
local function jsonString(body, key)
    local at = body:match('"' .. key .. '"%s*:%s*"()')
    if not at then return nil end
    local out, i = {}, at
    while i <= #body do
        local c = body:sub(i, i)
        if c == '"' then return table.concat(out) end
        if c == '\\' then
            local escape = body:sub(i + 1, i + 1)
            if escape == 'u' then
                local code = tonumber(body:sub(i + 2, i + 5), 16)
                out[#out + 1] = code and code >= 32 and code <= 255 and string.char(code) or '?'
                i = i + 6
            else
                out[#out + 1] = (escape == '"' or escape == '\\' or escape == '/') and escape or ' '
                i = i + 2
            end
        else
            out[#out + 1], i = c, i + 1
        end
    end
end

-- The address and provider of an ipwho.is answer; nil for whatever it lacks.
function ParseAnswer(body)
    body = tostring(body or '')
    if body:match('"success"%s*:%s*false') then return nil, nil end
    local address = jsonString(body, 'ip')
    if address and not (#address <= 45 and address:match('^[%x%.:]+$') and address:match('[%.:]')) then address = nil end
    local connection = body:match('"connection"%s*:%s*(%b{})')
    local name = connection and jsonString(connection, 'isp')
    if name == '' then name = nil end
    return address, name
end

local function show(online)
    option('PublicIP', 'Text', online and ip or '--')
    -- A long IPv6 address ends in an ellipsis; hovering shows all of it on two
    -- lines over this row and the next (Parallax ships no tooltips).
    local long = online and ip and ip:find(':', 1, true) and ip
    local half = long and (long:find(':', math.floor(#long / 2), true) or math.floor(#long / 2))
    option('PublicIPFull', 'Text', long and (long:sub(1, half) .. '\n' .. long:sub(half + 1)) or '')
    option('PublicIP', 'MouseOverAction', long and '[!ShowMeter MeterConnectionPublicIPFull][!Redraw]' or '')
    if not long then SKIN:Bang('!HideMeter', 'MeterConnectionPublicIPFull') end
    option('Provider', 'Text', online and provider and Core.safe(provider) or '--')
    local ms = replied and read('MeasureNetworkPing')
    option('Ping', 'Text', online and ms and ms >= 0 and (ms < 1 and '<1 ms' or string.format('%.0f ms', ms)) or '--')
end

local function ask()
    asked = candidate
    inflight = {signature = candidate, tick = ticks}
    SKIN:Bang('!EnableMeasure', 'MeasureNetworkPublicIP')
    -- The measure updates only on request: its first update starts the first
    -- download, and the Update command every later one.
    SKIN:Bang('!CommandMeasure', 'MeasureNetworkPublicIP', 'Update')
    SKIN:Bang('!UpdateMeasure', 'MeasureNetworkPublicIP')
end

-- False when there is no question, or the connection changed since it was asked.
local function answered()
    local question = inflight
    inflight = nil
    return question ~= nil and question.signature == candidate and question.signature == asked
end

function PublicReady()
    local body = read('MeasureNetworkPublicIP', true)
    local current = answered()
    SKIN:Bang('!DisableMeasure', 'MeasureNetworkPublicIP')
    if not current then return end
    ip, provider = ParseAnswer(body)
    show(true)
end

-- A ping finished: until then the measure holds nothing for this connection.
function PingDone() replied = true end

function PublicFailed()
    answered()
    SKIN:Bang('!DisableMeasure', 'MeasureNetworkPublicIP')
end

function Initialize()
    Core = dofile(SELF:GetOption('CoreFile'))
    shown, ticks = {}, 0
    candidate, stable, asked, inflight, ip, provider, replied = nil, 0, nil, nil, nil, nil, false
    local seconds = tonumber(SKIN:GetVariable('NetworkPingSeconds', '30'))
    if not seconds or seconds % 1 ~= 0 or seconds < 1 or seconds > 3600 then seconds = 30 end
    SKIN:Bang('!SetOption', 'MeasureNetworkPing', 'UpdateRate', tostring(seconds))
end

function Update()
    ticks = ticks + 1
    local online = read('MeasureConnectionInternet') == 1
    if not online then
        -- Ask again when the internet returns.
        candidate, stable, asked, ip, provider, replied = nil, 0, nil, nil, nil, false
        show(false)
        return 0
    end
    local signature = table.concat({read('MeasureNetworkGuid', true), read('MeasureConnectionGateway', true),
        read('MeasureConnectionWiFiSSID', true)}, '|')
    if signature ~= candidate then
        -- The last reply was for the connection before this one.
        if candidate ~= nil then replied = false end
        candidate, stable, asked, ip, provider = signature, 0, nil, nil, nil
    else
        stable = stable + 1
    end
    -- A request that never reports back is given up after a minute.
    if inflight and ticks - inflight.tick > 60 then inflight = nil end
    -- Wait two ticks for a joining connection to settle, then ask once.
    if stable >= 2 and candidate ~= asked and not inflight then ask() end
    show(true)
    return 1
end
