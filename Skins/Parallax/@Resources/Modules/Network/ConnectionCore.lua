-- Original Parallax connection presentation. No I/O, telemetry polling, or state writes.
-- Native SysInfo link rates are already bits per second; WiFiStatus rates only prove a connection.
local M = {}

local function trim(value)
    return tostring(value or ''):match('^%s*(.-)%s*$')
end

function M.configureWifi(enabledRaw, indexRaw)
    if enabledRaw ~= '0' and enabledRaw ~= '1' then
        return { enabled = false, index = 0, error = 'Wi-Fi enable must be 0 or 1.' }
    end
    local index = type(indexRaw) == 'string' and indexRaw:match('^%d+$') and tonumber(indexRaw)
    if not index or index < 0 or index > 63 or index ~= math.floor(index) then
        return { enabled = false, index = 0, error = 'Wi-Fi source must be a whole index from 0 to 63.' }
    end
    return { enabled = enabledRaw == '1', index = index }
end

local knownPhy = {
    ['802.11a'] = true, ['802.11ac'] = true, ['802.11ad'] = true,
    ['802.11ax'] = true, ['802.11be'] = true, ['802.11b'] = true,
    ['802.11g'] = true, ['802.11n'] = true,
    ['dsss'] = true, ['fhss'] = true, ['ir-band'] = true
}

-- Wi-Fi Alliance generation names. 802.11a/b/g/ad and the legacy PHYs have no
-- generation shown, and 6E is a band, not a PHY, so ax is always "Wi-Fi 6".
local generation = {
    ['802.11n'] = 'Wi-Fi 4', ['802.11ac'] = 'Wi-Fi 5', ['802.11ax'] = 'Wi-Fi 6', ['802.11be'] = 'Wi-Fi 7'
}

-- Band and channel of the interface connected to `ssid`, from `netsh wlan show
-- interfaces` output ("Band : 5 GHz" on Windows 11 24H2 and later, "Channel : 36"
-- on Windows 10 and 11; the labels are English-only). Returns band, channel (either
-- may be nil), or nothing when no block matches or it carries neither.
function M.parseBand(Core, output, ssid)
    ssid = trim(ssid)
    if ssid == '' then return nil end
    local blocks, current = {}, nil
    for line in tostring(output or ''):gmatch('[^\r\n]+') do
        local key, value = line:match('^%s*([%w ]-)%s*:%s*(.-)%s*$')
        if key == 'Name' then current = {}; blocks[#blocks + 1] = current end
        if current and key and current[key] == nil then current[key] = value end
    end
    for _, block in ipairs(blocks) do
        if block.SSID and (Core.safe(block.SSID)) == ssid then
            local band = block.Band and block.Band:match('^%d+%.?%d* GHz$')
            local channel = block.Channel and block.Channel:match('^%d+$')
            if band or channel then return band, channel end
        end
    end
end

local function positive(Core, value)
    return Core.finite(value) and value > 0
end

local function provided(value)
    value = trim(value)
    return value ~= '' and value ~= '-1' and value ~= '0' and value ~= '???'
end

local function address(value)
    local text = trim(value)
    if not provided(text) or text == '0.0.0.0' or text == '::' then return '--' end
    return text
end

local function validConfig(Core, config)
    return not config.error and Core.finite(config.index) and config.index >= 0 and config.index <= 63
        and config.index == math.floor(config.index) and type(config.enabled) == 'boolean'
end

-- What WiFiStatus reports: the SSID, whether it is still joining, and whether a
-- known protocol or a link rate proves a connection.
local function wifiReading(Core, wifi)
    local ssid, phy = trim(wifi.ssid), trim(wifi.phy)
    local lower = ssid:lower()
    local pending = provided(ssid) and (lower:match('%(authorizing%.%.%.%)$') or lower:match('%(connecting%.%.%.%)$'))
    local usablePhy = knownPhy[phy:lower()] == true
    local known = provided(ssid) and (usablePhy or positive(Core, wifi.receiveRate) or positive(Core, wifi.transmitRate))
    return { ssid = ssid, phy = phy, pending = pending and true or false, usablePhy = usablePhy,
        connected = not pending and known and true or false }
end

local function signalColor(quality)
    return quality <= 25 and 'DangerColor' or quality <= 50 and 'WarningColor' or 'GoodColor'
end

local function quality(Core, value)
    if Core.finite(value) and value >= 0 and value <= 100 then return value end
end

-- "255.255.255.0" gives 24. nil for anything but a contiguous IPv4 mask.
function M.prefixLength(mask)
    local octets = { trim(mask):match('^(%d+)%.(%d+)%.(%d+)%.(%d+)$') }
    if #octets ~= 4 then return nil end
    local length, ended = 0, false
    for _, octet in ipairs(octets) do
        local n = tonumber(octet)
        if n > 255 then return nil end
        for bit = 7, 0, -1 do
            if math.floor(n / 2 ^ bit) % 2 == 1 then
                if ended then return nil end
                length = length + 1
            else
                ended = true
            end
        end
    end
    if length > 0 then return length end
end

-- The larger of inbound traffic as a share of receive speed and outbound as a
-- share of transmit speed, 0 to 100. A direction without a link speed is left
-- out; nil when neither has one or a rate is missing.
function M.linkUse(Core, inbound, outbound, receiveSpeed, transmitSpeed)
    local percent
    for _, pair in ipairs({ { inbound, receiveSpeed }, { outbound, transmitSpeed } }) do
        local rate, speed = pair[1], pair[2]
        if positive(Core, speed) then
            if not Core.finite(rate) or rate < 0 then return nil end
            percent = math.max(percent or 0, math.min(100, rate / speed * 100))
        end
    end
    return percent
end

-- Lucide icon for a signal level; the full icon when changing is switched off.
function M.wifiIcon(Core, value, levels)
    value = quality(Core, value)
    if not levels or not value then return 'wifi' end
    return value <= 25 and 'wifi-zero' or value <= 50 and 'wifi-low' or value <= 75 and 'wifi-high' or 'wifi'
end

-- True when `netsh wlan show interfaces` says the Wi-Fi radio is switched off
-- ("Radio status : Hardware On" then "Software Off"; English-only). The block
-- named like the adapter decides; with no such block, every block must say off.
function M.radioOff(output, alias)
    local blocks, current = {}, nil
    for line in tostring(output or ''):gmatch('[^\r\n]+') do
        local name = line:match('^%s*Name%s*:%s*(.-)%s*$')
        if name then current = { name = name, off = false }; blocks[#blocks + 1] = current end
        if current then
            local status = line:gsub('^%s*Radio status%s*:', '')
            status = trim(status)
            if status == 'Software Off' or status == 'Hardware Off' then current.off = true end
        end
    end
    if #blocks == 0 then return false end
    for _, block in ipairs(blocks) do
        if block.name:lower() == trim(alias):lower() then return block.off end
    end
    for _, block in ipairs(blocks) do
        if not block.off then return false end
    end
    return true
end

-- Everything the panel shows, for every connection state. Pure: `memory` carries
-- what the controller learned earlier (lastWiFi, radioOff, bandText, levels).
-- bandText: nil while the query runs, false when unavailable, else the text.
function M.panel(Core, adapter, wifi, config, memory)
    adapter, wifi, memory = adapter or {}, wifi or {}, memory or {}
    config = config or M.configureWifi('0', '0')
    local result = {
        icon = 'network', line1 = 'Not connected', line2 = '--', name = 'Adapter unavailable',
        internet = '--', gateway = '--', dns = '--', ip = '--', mac = '--',
        receiveLink = '--', transmitLink = '--', ssid = '', wifiConnected = false,
        barLabel = 'Link use', barText = '--', barPercent = nil, barColor = 'MutedColor'
    }
    local identity = Core.identity(adapter)
    local up = identity ~= nil and adapter.status == 1 and adapter.state ~= -1
    if identity then
        local alias, description = trim(adapter.alias), trim(adapter.description)
        result.name = provided(description) and description or provided(alias) and alias or 'Selected adapter'
        result.mac = address(adapter.mac)
        result.internet = adapter.internet == 1 and 'Connected' or adapter.internet == -1 and 'No internet' or '--'
    else
        result.name = 'Selected: ' .. trim(adapter.selector)
    end
    if up then
        local ip, prefix = address(adapter.ip), M.prefixLength(adapter.netmask)
        result.ip = ip ~= '--' and prefix and ip:match('^%d+%.%d+%.%d+%.%d+$') and (ip .. '/' .. prefix) or ip
        result.gateway, result.dns = address(adapter.gateway), address(adapter.dns)
        result.receiveLink = positive(Core, adapter.receiveSpeed) and Core.rate(adapter.receiveSpeed, 'bits') or '--'
        result.transmitLink = positive(Core, adapter.transmitSpeed) and Core.rate(adapter.transmitSpeed, 'bits') or '--'
        result.active = adapter.type == 71 and 'wifi' or adapter.type == 6 and 'ethernet' or 'other'
    end

    -- The block follows the active adapter. With none, the Wi-Fi states stay up
    -- when Wi-Fi was the last active adapter (or is the one selected).
    local showWiFi
    if up then
        showWiFi = adapter.type == 71
    else
        showWiFi = memory.lastWiFi == true or (identity ~= nil and adapter.type == 71)
    end

    if showWiFi then
        result.barLabel, result.icon, result.line1 = 'Signal', 'wifi', 'Wi-Fi'
        if not validConfig(Core, config) then
            result.line2 = 'Check Wi-Fi settings'
        elseif not config.enabled then
            result.line2 = 'Details off'
        else
            local reading = wifiReading(Core, wifi)
            if reading.pending then
                local name = reading.ssid:gsub('%s*%([%a]+%.%.%.%)$', '')
                result.icon, result.line2 = 'wifi-cog', 'Pending'
                if name ~= '' then result.line1, result.ssid = name, name end
            elseif up and reading.connected then
                result.line1, result.ssid, result.wifiConnected = reading.ssid, reading.ssid, true
                local standard = reading.usablePhy and (generation[reading.phy:lower()] or reading.phy) or nil
                local band = memory.bandText == false and 'Band unavailable' or memory.bandText or 'Checking band...'
                result.line2 = standard and (standard .. ' | ' .. band) or band
                local level = quality(Core, wifi.quality)
                result.icon = M.wifiIcon(Core, level, memory.levels ~= false)
                if level then
                    result.barPercent, result.barText = level, string.format('%.0f%%', level)
                    result.barColor = signalColor(level)
                else
                    result.barText = 'Unavailable'
                end
            elseif up then
                -- Windows says the adapter is connected but reports no Wi-Fi details.
                result.line2 = 'Details unavailable'
            elseif memory.radioOff then
                result.icon, result.line2 = 'wifi-off', 'Turned off'
            else
                result.icon, result.line2 = 'wifi-cog', 'Not connected'
            end
        end
    elseif up then
        if adapter.type == 6 then
            result.icon, result.line1, result.line2 = 'ethernet-port', 'Ethernet', 'Wired'
        else
            local alias = trim(adapter.alias)
            result.line1, result.line2 = 'Other connection', provided(alias) and alias or '--'
        end
    end

    if up and not showWiFi then
        local percent = M.linkUse(Core, adapter.inbound, adapter.outbound, adapter.receiveSpeed, adapter.transmitSpeed)
        if percent then
            result.barPercent, result.barText = percent, string.format('%.0f%%', percent)
            result.barColor = 'AccentColor'
        end
    end

    for key, value in pairs(result) do
        if type(value) == 'string' then result[key] = Core.safe(value) end
    end
    return result
end

return M
