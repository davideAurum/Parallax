-- Synthetic connection fixtures exercise presentation only; no Wi-Fi API is called.
local Suite = {}

function Suite.run(Core, Connection, fixtures)
    local passed, failed, report = 0, 0, {}
    local function equal(actual, expected, label)
        if actual ~= expected then error((label or 'value') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual), 2) end
    end
    local function truth(value, label) if not value then error(label or 'expected true', 2) end end
    local function contains(value, part) truth(tostring(value):find(part, 1, true), 'expected ' .. tostring(value) .. ' to contain ' .. part) end
    local function test(name, body)
        local ok, err = pcall(body)
        if ok then passed = passed + 1; report[#report + 1] = 'PASS: ' .. name
        else failed = failed + 1; report[#report + 1] = 'FAIL: ' .. name .. ': ' .. tostring(err) end
    end
    local function adapter(overrides)
        local a = { selector = 'Best', alias = 'Ethernet', description = 'Synthetic test adapter',
            guid = '{12345678-1234-1234-1234-123456789ABC}', status = 1, state = 1, type = 6,
            ip = '192.0.2.2', gateway = '192.0.2.1', receiveSpeed = 1000000000, transmitSpeed = 1000000000 }
        for k, v in pairs(overrides or {}) do a[k] = v end
        return a
    end
    local function wifi(overrides)
        local w = { ssid = 'Synthetic WLAN', quality = 80, phy = '802.11ax', receiveRate = 1200000000, transmitRate = 600000000 }
        for k, v in pairs(overrides or {}) do w[k] = v end
        return w
    end
    local function panel(a, w, memory, config)
        return Connection.panel(Core, a or adapter(), w or wifi(), config or Connection.configureWifi('1', '0'), memory or {})
    end
    local function full(overrides)
        local a = adapter({netmask = '255.255.255.0', mac = '00-11-22-33-44-55', dns = '192.0.2.53',
            internet = 1, inbound = 30000000, outbound = 2000000})
        for k, v in pairs(overrides or {}) do a[k] = v end
        return a
    end
    local function onWiFi(overrides)
        local a = full({type = 71, alias = 'Wi-Fi', description = 'Synthetic wireless'})
        for k, v in pairs(overrides or {}) do a[k] = v end
        return a
    end
    test('configuration accepts only enabled flags and bounded digit indexes', function()
        for _, raw in ipairs({'0', '1', '63', '00'}) do
            local c = Connection.configureWifi('1', raw)
            equal(c.enabled, true); equal(c.index, tonumber(raw)); equal(c.error, nil)
        end
        local disabled = Connection.configureWifi('0', '7')
        equal(disabled.enabled, false); equal(disabled.index, 7); equal(disabled.error, nil)
    end)
    test('invalid enabled values never reach a native index', function()
        for _, raw in ipairs({'', 'true', '2', '-1', ' 1 ', 1, true}) do
            local c = Connection.configureWifi(raw, '3')
            equal(c.enabled, false); equal(c.index, 0); truth(c.error)
        end
        equal(Connection.configureWifi(nil, '0').enabled, false)
    end)
    test('negative, nonnumeric, fractional and oversized indexes disable querying', function()
        for _, raw in ipairs({'', '-1', '+1', '1.0', '1e1', '0x10', '64', '999999999999999999999', 'Best', ' 1 ', 1}) do
            local c = Connection.configureWifi('1', raw)
            equal(c.enabled, false); equal(c.index, 0); truth(c.error)
        end
        equal(Connection.configureWifi('1', nil).enabled, false)
        truth(Connection.configureWifi('0', '-1').error)
    end)
    test('verified adapter metadata and native link units are preserved', function()
        local d = panel()
        equal(d.name, 'Synthetic test adapter'); equal(d.ip, '192.0.2.2'); equal(d.gateway, '192.0.2.1')
        equal(d.receiveLink, '1.0 Gbit/s'); equal(d.transmitLink, '1.0 Gbit/s')
    end)
    test('invalid named fallback suppresses all selected-adapter data', function()
        local d = panel(full({selector = 'Missing NIC'}))
        equal(d.name, 'Selected: Missing NIC'); equal(d.line1, 'Not connected')
        for _, key in ipairs({'ip', 'gateway', 'dns', 'mac', 'internet', 'receiveLink', 'transmitLink', 'barText'}) do equal(d[key], '--', key) end
    end)
    test('no valid adapter identity leaves internet unknown, even when Windows says no', function()
        equal(panel(full({guid = '0', internet = -1})).internet, '--')
    end)
    test('missing GUID rejects even otherwise plausible adapter metadata', function()
        local d = panel(adapter({guid = '0'}))
        contains(d.name, 'Selected: '); equal(d.receiveLink, '--')
    end)
    test('down adapters retain model identity while hiding addresses and links', function()
        for _, status in ipairs({-3, -2, -1, 0, 2, 3}) do
            local d = panel(adapter({status = status}))
            equal(d.name, 'Synthetic test adapter'); equal(d.line1, 'Not connected')
            equal(d.ip, '--'); equal(d.gateway, '--'); equal(d.receiveLink, '--'); equal(d.transmitLink, '--')
        end
    end)
    test('media disconnection overrides operational Up', function()
        local d = panel(adapter({state = -1}))
        equal(d.receiveLink, '--'); equal(d.ip, '--')
    end)
    test('panel name prefers the model description and falls back to the alias', function()
        equal(panel(adapter({alias = ''})).name, 'Synthetic test adapter')
        equal(panel(adapter({description = ''})).name, 'Ethernet')
        equal(panel(adapter({alias = '', description = ''})).name, 'Selected adapter')
    end)
    test('unspecified addresses and nonpositive links remain unavailable', function()
        local d = panel(adapter({ip = '0.0.0.0', gateway = '::', receiveSpeed = 0, transmitSpeed = -1}))
        equal(d.ip, '--'); equal(d.gateway, '--'); equal(d.receiveLink, '--'); equal(d.transmitLink, '--')
        equal(panel(adapter({receiveSpeed = math.huge})).receiveLink, '--')
    end)
    local wireless = adapter({type = 71})
    test('disabled Wi-Fi cannot leak retained native readings or a signal bar', function()
        local d = panel(wireless, nil, {}, Connection.configureWifi('0', '0'))
        equal(d.ssid, ''); equal(d.barText, '--'); equal(d.barPercent, nil); equal(d.line2, 'Details off')
    end)
    test('malformed configuration objects fail closed', function()
        for _, c in ipairs({{enabled = true, index = -1}, {enabled = true, index = 64}, {enabled = '1', index = 0}}) do
            local d = panel(wireless, nil, {}, c)
            equal(d.line2, 'Check Wi-Fi settings'); equal(d.barPercent, nil)
        end
    end)
    test('native SSID error sentinels suppress plausible stale Wi-Fi values', function()
        for _, ssid in ipairs({'', ' ', '-1', '0'}) do
            local d = panel(wireless, wifi({ssid = ssid}))
            equal(d.ssid, ''); equal(d.barPercent, nil)
        end
    end)
    test('pending native SSIDs never present connection quality as current', function()
        for _, suffix in ipairs({'(connecting...)', '(authorizing...)'}) do
            local d = panel(wireless, wifi({ssid = 'Synthetic WLAN' .. suffix}))
            equal(d.line1, 'Synthetic WLAN'); equal(d.line2, 'Pending'); equal(d.barText, '--'); equal(d.barPercent, nil)
        end
    end)
    test('SSID alone with only numeric zeros is insufficient connection proof', function()
        local d = panel(wireless, wifi({phy = '0', receiveRate = 0, transmitRate = 0, quality = 0}))
        equal(d.ssid, ''); equal(d.barPercent, nil)
    end)
    test('connected signal zero is real weak quality and keeps its bar value', function()
        local d = panel(wireless, wifi({quality = 0, receiveRate = 0, transmitRate = 0}))
        equal(d.ssid, 'Synthetic WLAN'); equal(d.barText, '0%'); equal(d.barPercent, 0); equal(d.barColor, 'DangerColor')
    end)
    test('unknown PHY can use a positive native link to prove querying', function()
        local d = panel(wireless, wifi({phy = '???', quality = 0}))
        equal(d.ssid, 'Synthetic WLAN'); equal(d.barPercent, 0); equal(d.line2, 'Checking band...')
    end)
    test('invalid signal quality is withheld without fabricating zero', function()
        for _, quality in ipairs({-1, 101, math.huge, -math.huge, 0/0, '80'}) do
            local d = panel(wireless, wifi({quality = quality}))
            equal(d.ssid, 'Synthetic WLAN'); equal(d.barText, 'Unavailable'); equal(d.barPercent, nil)
            equal(d.barColor, 'MutedColor')
        end
    end)
    test('quality colors and values cover weak, moderate and strong readings', function()
        for _, fixture in ipairs({{25, 'DangerColor'}, {26, 'WarningColor'}, {50, 'WarningColor'}, {51, 'GoodColor'}, {100, 'GoodColor'}}) do
            local d = panel(wireless, wifi({quality = fixture[1]}))
            equal(d.barPercent, fixture[1]); equal(d.barColor, fixture[2])
        end
    end)
    test('recognized PHY reports the Wi-Fi generation', function()
        for phy, text in pairs({['802.11n'] = 'Wi-Fi 4', ['802.11ac'] = 'Wi-Fi 5', ['802.11ax'] = 'Wi-Fi 6',
            ['802.11be'] = 'Wi-Fi 7', ['802.11AX'] = 'Wi-Fi 6', ['802.11g'] = '802.11g', ['dsss'] = 'dsss'}) do
            equal(panel(wireless, wifi({phy = phy}), {bandText = '5 GHz'}).line2, text .. ' | 5 GHz')
        end
    end)
    test('a hostile SSID is sanitized', function()
        for _, ssid in ipairs({'SSID #CURRENTCONFIG# [!Quit]\nline', '[!Quit](connecting...)'}) do
            for key, value in pairs(panel(wireless, wifi({ssid = ssid}))) do
                if type(value) == 'string' then truth(not value:find('[%c#%[%]]'), key .. ' contains executable delimiters') end
            end
        end
    end)
    test('missing source tables remain explicitly unavailable', function()
        local d = Connection.panel(Core, {}, {}, Connection.configureWifi('1', '0'))
        equal(d.ip, '--'); equal(d.ssid, ''); equal(d.barPercent, nil)
    end)

    local function shows(d, icon, line1, line2, label, value)
        equal(d.icon, icon, 'icon'); equal(d.line1, line1, 'line 1'); equal(d.line2, line2, 'line 2')
        equal(d.barLabel, label, 'bar label'); equal(d.barText, value, 'bar value')
    end

    test('panel: Ethernet shows port, Wired and link use of the busier direction', function()
        local d = panel(full())
        shows(d, 'ethernet-port', 'Ethernet', 'Wired', 'Link use', '3%')
        equal(d.barPercent, 3); equal(d.active, 'ethernet')
        equal(d.ip, '192.0.2.2/24'); equal(d.mac, '00-11-22-33-44-55'); equal(d.gateway, '192.0.2.1')
        equal(d.dns, '192.0.2.53'); equal(d.internet, 'Connected')
        equal(d.receiveLink, '1.0 Gbit/s'); equal(d.transmitLink, '1.0 Gbit/s')
        equal(d.ssid, '', 'Wi-Fi details never show above Ethernet')
    end)
    test('panel: link use takes each direction against its own speed, capped at 100', function()
        equal(Connection.linkUse(Core, 0, 50, 1000, 100), 50)
        equal(Connection.linkUse(Core, 0, 0, 1000, 1000), 0)
        equal(Connection.linkUse(Core, 5000, 0, 1000, 1000), 100)
        equal(Connection.linkUse(Core, 100, 900, 1000, 0), 10)
        equal(Connection.linkUse(Core, 100, 900, 0, -1), nil)
        equal(Connection.linkUse(Core, nil, 0, 1000, 1000), nil)
        equal(panel(full({receiveSpeed = 0, transmitSpeed = 0})).barText, '--')
        equal(panel(full({inbound = false})).barText, '--')
    end)
    test('panel: connected Wi-Fi shows SSID, generation, band and signal', function()
        local d = panel(onWiFi(), wifi({quality = 87}), {bandText = '5 GHz (36)'})
        shows(d, 'wifi', 'Synthetic WLAN', 'Wi-Fi 6 | 5 GHz (36)', 'Signal', '87%')
        equal(d.barPercent, 87); equal(d.barColor, 'GoodColor'); equal(d.wifiConnected, true)
        equal(d.mac, '00-11-22-33-44-55'); equal(d.receiveLink, '1.0 Gbit/s')
        equal(panel(onWiFi(), nil, {}).line2, 'Wi-Fi 6 | Checking band...')
        equal(panel(onWiFi(), nil, {bandText = false}).line2, 'Wi-Fi 6 | Band unavailable')
        equal(panel(onWiFi(), wifi({phy = '802.11g'}), {bandText = '2.4 GHz'}).line2, '802.11g | 2.4 GHz')
        equal(panel(onWiFi(), wifi({phy = '???'}), {bandText = '2.4 GHz'}).line2, '2.4 GHz')
        equal(panel(onWiFi(), wifi({quality = -1})).barText, 'Unavailable')
    end)
    test('panel: Wi-Fi icon follows the signal level unless switched off', function()
        for _, fixture in ipairs({{0, 'wifi-zero'}, {25, 'wifi-zero'}, {26, 'wifi-low'}, {50, 'wifi-low'},
            {51, 'wifi-high'}, {75, 'wifi-high'}, {76, 'wifi'}, {100, 'wifi'}}) do
            equal(panel(onWiFi(), wifi({quality = fixture[1]})).icon, fixture[2], tostring(fixture[1]))
            equal(panel(onWiFi(), wifi({quality = fixture[1]}), {levels = false}).icon, 'wifi')
        end
    end)
    test('panel: joining, not connected and radio off', function()
        local joining = wifi({ssid = 'Synthetic WLAN(connecting...)'})
        shows(panel(onWiFi({status = -1, state = -1}), joining), 'wifi-cog', 'Synthetic WLAN', 'Pending', 'Signal', '--')
        local down = onWiFi({status = -1, state = -1, internet = -1})
        local d = panel(down, wifi({ssid = ''}))
        shows(d, 'wifi-cog', 'Wi-Fi', 'Not connected', 'Signal', '--')
        equal(d.ip, '--'); equal(d.gateway, '--'); equal(d.dns, '--'); equal(d.receiveLink, '--')
        equal(d.internet, 'No internet'); equal(d.active, nil)
        equal(d.mac, '00-11-22-33-44-55', 'hardware address stays')
        shows(panel(down, wifi({ssid = ''}), {radioOff = true}), 'wifi-off', 'Wi-Fi', 'Turned off', 'Signal', '--')
        shows(panel(down, wifi(), {}), 'wifi-cog', 'Wi-Fi', 'Not connected', 'Signal', '--')
    end)
    test('panel: connected Wi-Fi adapter without details is not called disconnected', function()
        shows(panel(onWiFi(), wifi({ssid = ''})), 'wifi', 'Wi-Fi', 'Details unavailable', 'Signal', '--')
    end)
    test('panel: Wi-Fi queries off or misconfigured', function()
        local off = panel(onWiFi(), nil, {}, Connection.configureWifi('0', '0'))
        shows(off, 'wifi', 'Wi-Fi', 'Details off', 'Signal', '--')
        equal(off.ssid, '')
        shows(panel(onWiFi(), nil, {}, Connection.configureWifi('1', '-1')), 'wifi', 'Wi-Fi', 'Check Wi-Fi settings', 'Signal', '--')
    end)
    test('panel: another adapter shows Windows name and link use', function()
        local d = panel(full({type = 53, alias = 'Work VPN'}), wifi(), {lastWiFi = true})
        shows(d, 'network', 'Other connection', 'Work VPN', 'Link use', '3%')
        equal(d.active, 'other'); equal(d.ssid, '')
        equal(panel(full({type = 131, receiveSpeed = 0, transmitSpeed = 0})).barText, '--')
    end)
    test('panel: no usable adapter follows the last active adapter', function()
        local none = {selector = 'Best', guid = '0'}
        shows(panel(none, wifi({ssid = ''}), {}), 'network', 'Not connected', '--', 'Link use', '--')
        shows(panel(none, wifi({ssid = ''}), {lastWiFi = true}), 'wifi-cog', 'Wi-Fi', 'Not connected', 'Signal', '--')
        shows(panel(none, wifi({ssid = ''}), {lastWiFi = true, radioOff = true}), 'wifi-off', 'Wi-Fi', 'Turned off', 'Signal', '--')
        local unplugged = full({status = -1, state = -1})
        shows(panel(unplugged, wifi({ssid = ''}), {}), 'network', 'Not connected', '--', 'Link use', '--')
        shows(panel(unplugged, wifi({ssid = ''}), {lastWiFi = true}), 'wifi-cog', 'Wi-Fi', 'Not connected', 'Signal', '--')
    end)
    test('panel: internet status is independent of addresses', function()
        local d = panel(full({internet = -1}))
        equal(d.internet, 'No internet'); equal(d.gateway, '192.0.2.1'); equal(d.dns, '192.0.2.53')
        equal(panel(full({internet = 0})).internet, '--')
    end)
    test('panel: prefix length accepts only contiguous IPv4 masks', function()
        for mask, length in pairs({['255.255.255.0'] = 24, ['255.255.240.0'] = 20, ['255.255.255.255'] = 32, ['128.0.0.0'] = 1}) do
            equal(Connection.prefixLength(mask), length, mask)
        end
        for _, mask in ipairs({'', '0', '0.0.0.0', '255.0.255.0', '256.0.0.0', 'ffff::', '255.255.255'}) do
            equal(Connection.prefixLength(mask), nil, mask)
        end
        equal(panel(full({netmask = ''})).ip, '192.0.2.2')
        equal(panel(full({ip = '2001:db8::2', netmask = '255.255.255.0'})).ip, '2001:db8::2')
    end)
    test('panel: netsh radio status', function()
        local function netsh(name, software)
            return '    Name                   : ' .. name .. '\r\n    State                  : disconnected\r\n'
                .. '    Radio status           : Hardware On\r\n                             Software ' .. software .. '\r\n'
        end
        equal(Connection.radioOff(netsh('Wi-Fi', 'Off'), 'Wi-Fi'), true)
        equal(Connection.radioOff(netsh('Wi-Fi', 'On'), 'Wi-Fi'), false)
        equal(Connection.radioOff(netsh('Wi-Fi', 'On') .. netsh('Wi-Fi 2', 'Off'), 'wi-fi 2'), true)
        equal(Connection.radioOff(netsh('Wi-Fi', 'On') .. netsh('Wi-Fi 2', 'Off'), 'Ethernet'), false)
        equal(Connection.radioOff(netsh('Wi-Fi', 'Off'), 'Ethernet'), true)
        equal(Connection.radioOff('Name : Wi-Fi\r\nRadio status : Hardware Off', 'Wi-Fi'), true)
        equal(Connection.radioOff('', 'Wi-Fi'), false)
        equal(Connection.radioOff('Name : Wi-Fi\r\nSSID : Software Off', 'Wi-Fi'), false)
    end)
    test('panel: external strings are sanitized', function()
        local d = panel(full({type = 53, alias = 'VPN #x# [!Quit]', description = 'Model\n[!Quit]', mac = '#x#', dns = '[evil]'}))
        for key, value in pairs(d) do
            if type(value) == 'string' then truth(not value:find('[%c#%[%]]'), key .. ' contains executable delimiters') end
        end
    end)

    local function read(path)
        local file = assert(io.open(path, 'rb'))
        local data = assert(file:read('*a'))
        assert(file:close())
        return data
    end
    local meterNames, measureNames = {}, {}
    for name in ('\n' .. read(fixtures.moduleRoot .. '\\ConnectionMeters.inc')):gmatch('\n%s*%[([^%]\r\n]+)%]') do meterNames[name] = true end
    for name in ('\n' .. read(fixtures.moduleRoot .. '\\ConnectionMeasures.inc')):gmatch('\n%s*%[([^%]\r\n]+)%]') do measureNames[name] = true end
    -- Identity comes from Network's traffic bank in the same skin.
    for name in ('\n' .. read(fixtures.moduleRoot .. '\\Measures.inc')):gmatch('\n%s*%[([^%]\r\n]+)%]') do measureNames[name] = true end
    local function sections(path)
        local result, current = {}, nil
        for line in (read(path) .. '\n'):gmatch('([^\r\n]*)\r?\n') do
            local name = line:match('^%[([^%]]+)%]$')
            if name then current = {}; result[name] = current
            elseif current then
                local key, value = line:match('^([%w_]+)=(.*)$')
                if key then current[key] = value end
            end
        end
        return result
    end
    local wifiNames = {'SSID', 'Quality', 'PHY', 'Rx', 'Tx'}
    local function controller(overrides)
        local mock = {calls = {}, visible = {}, latest = {}, adapter = onWiFi(), wifi = wifi(), missing = {}, reads = {},
            dimensions = {SignalWidth = 188, SignalHeight = 3}, sampled = 1,
            variables = { NetworkInterface = 'Best', NetworkWiFiEnabled = '1',
                NetworkWiFiInterface = '0', GoodColor = '20,200,20', WarningColor = '200,150,20',
                DangerColor = '200,20,20', MutedColor = '150,150,150', ['@'] = 'C:\\ParallaxTest\\@Resources\\' }}
        for key, value in pairs(overrides or {}) do mock.variables[key] = value end
        local fields = {Alias = 'alias', Description = 'description', Guid = 'guid', Status = 'status',
            State = 'state', Type = 'type', IP = 'ip', Gateway = 'gateway',
            RxLink = 'receiveSpeed', TxLink = 'transmitSpeed',
            Mask = 'netmask', MAC = 'mac', DNS = 'dns', Internet = 'internet', In = 'inbound', Out = 'outbound'}
        local wifiFields = {WiFiSSID = 'ssid', WiFiQuality = 'quality', WiFiPHY = 'phy', WiFiRx = 'receiveRate', WiFiTx = 'transmitRate'}
        local skin = {}
        function skin:GetVariable(key, default) return mock.variables[key] or default end
        function skin:GetMeasure(name)
            truth(measureNames[name], 'unknown controller measure: ' .. name)
            mock.reads[name] = (mock.reads[name] or 0) + 1
            if mock.missing[name] then return nil end
            local suffix = name:match('^MeasureConnection(.+)$') or name:match('^MeasureNetwork(.+)$')
            if suffix == 'BandRun' then
                return {GetValue = function() return 0 end, GetStringValue = function() return mock.bandOutput or '' end}
            end
            if suffix == 'Controller' then return {GetValue = function() return mock.sampled end} end
            local source, key = mock.adapter, fields[suffix]
            if wifiFields[suffix] then source, key = mock.wifi, wifiFields[suffix] end
            truth(key, 'unmapped controller measure: ' .. name)
            return {GetValue = function() return source[key] end, GetStringValue = function() return source[key] end}
        end
        function skin:Bang(bang, ...)
            local args = {...}; mock.calls[#mock.calls + 1] = {bang = bang, args = args}
            if bang == '!SetOption' then
                truth(meterNames[args[1]] or measureNames[args[1]], 'unknown controller section: ' .. tostring(args[1]))
                if measureNames[args[1]] then
                    truth(args[1]:match('^MeasureConnectionWiFi'), 'controller changed a non-Wi-Fi measure')
                    truth(args[2] == 'WiFiIntfID' or args[2] == 'Disabled', 'unexpected native option mutation')
                    if args[2] == 'WiFiIntfID' then
                        truth(type(args[3]) == 'string' and args[3]:match('^%d+$'), 'unsafe native index text')
                        truth(tonumber(args[3]) <= 63, 'unsafe native index range')
                    end
                end
                mock.latest[args[1] .. ':' .. args[2]] = args[3]
            elseif bang == '!CommandMeasure' then
                truth(args[1] == 'MeasureConnectionBandRun' and args[2] == 'Run', 'unexpected controller command')
            elseif bang == '!EnableMeasure' or bang == '!DisableMeasure' then
                truth(measureNames[args[1]] and args[1]:match('^MeasureConnectionWiFi'), 'unknown Wi-Fi enable/disable target')
            elseif bang == '!ShowMeter' or bang == '!HideMeter' then
                truth(meterNames[args[1]] and args[1]:match('^MeterConnectionGlyph'), 'unknown icon target: ' .. tostring(args[1]))
                mock.visible[args[1]] = bang == '!ShowMeter' or nil
            else
                error('unexpected controller side effect: ' .. bang)
            end
        end
        local self = {}
        function self:GetOption(key)
            return fixtures.moduleRoot .. '\\' .. assert(({CoreFile = 'Core.lua', ConnectionCoreFile = 'ConnectionCore.lua'})[key], key)
        end
        function self:GetNumberOption(key, default) return mock.dimensions[key] or default end
        local env = setmetatable({SKIN = skin, SELF = self}, {__index = _G})
        local chunk = assert(loadfile(fixtures.moduleRoot .. '\\Connection.lua'))
        setfenv(chunk, env); chunk(); env.Initialize()
        function mock:tick() return env.Update() end
        function mock:count(bang)
            local n = 0; for _, call in ipairs(self.calls) do if call.bang == bang then n = n + 1 end end; return n
        end
        mock.environment = env
        return mock
    end
    test('controller initializes every Wi-Fi measure with one validated index', function()
        local mock = controller({NetworkWiFiInterface = '03'})
        equal(#mock.calls, 15); equal(mock:count('!EnableMeasure'), 5)
        for _, suffix in ipairs(wifiNames) do
            equal(mock.latest['MeasureConnectionWiFi' .. suffix .. ':WiFiIntfID'], '3')
            equal(mock.latest['MeasureConnectionWiFi' .. suffix .. ':Disabled'], '0')
        end
        equal(mock:count('!WriteKeyValue'), 0)
    end)
    test('invalid raw indexes disable all native Wi-Fi queries using safe index zero', function()
        for _, raw in ipairs({'-1', '64', 'not a number', '[!Quit]'}) do
            local mock = controller({NetworkWiFiInterface = raw})
            equal(mock:count('!DisableMeasure'), 5); equal(mock:count('!EnableMeasure'), 0)
            for _, suffix in ipairs(wifiNames) do
                equal(mock.latest['MeasureConnectionWiFi' .. suffix .. ':WiFiIntfID'], '0')
                equal(mock.latest['MeasureConnectionWiFi' .. suffix .. ':Disabled'], '1')
            end
            equal(mock:tick(), 0); equal(mock.latest['MeterConnectionLine2:Text'], 'Check Wi-Fi settings')
        end
    end)
    test('disabled module and malformed enable flag disable all five native fields', function()
        for _, flag in ipairs({'0', 'true'}) do
            local mock = controller({NetworkWiFiEnabled = flag})
            equal(mock:count('!DisableMeasure'), 5); equal(mock:count('!EnableMeasure'), 0)
            equal(mock:tick(), 0); equal(mock.latest['MeterConnectionSignal:Text'], '--')
        end
    end)
    test('controller polling targets real meters without native mutations or persisted writes', function()
        local mock = controller(); mock.calls = {}
        for i = 1, 65 do equal(mock:tick(), 1) end
        equal(mock.latest['MeterConnectionRx:Text'], '1.0 Gbit/s')
        equal(mock.latest['MeterConnectionName:Text'], 'Synthetic wireless')
        equal(mock.latest['MeterConnectionLine1:Text'], 'Synthetic WLAN')
        equal(mock.latest['MeterConnectionLine2:Text'], 'Wi-Fi 6 | Checking band...')
        equal(mock.latest['MeterConnectionSignalLabel:Text'], 'Signal')
        equal(mock.latest['MeterConnectionIP:Text'], '192.0.2.2/24')
        equal(mock.latest['MeterConnectionHeaderSignal:Text'], mock.latest['MeterConnectionSignal:Text'], 'header signal mirrors the Signal row')
        contains(mock.latest['MeterConnectionSignalBar:Shape2'], '150.400')
        for _, call in ipairs(mock.calls) do
            if call.bang ~= '!CommandMeasure' and call.bang ~= '!ShowMeter' then   -- the band query and the icon, checked below
                equal(call.bang, '!SetOption')
                truth(meterNames[call.args[1]], 'polling mutated a native measure')
                truth(call.args[2] ~= 'ToolTipText', 'polling set a tooltip on ' .. call.args[1])
            end
        end
        equal(mock:count('!CommandMeasure'), 1, 'the band query must run once per connection, not per tick')
        equal(mock:count('!WriteKeyValue'), 0); equal(mock:count('!Refresh'), 0)
        mock.calls = {}; mock:tick(); equal(#mock.calls, 0, 'unchanged display should not rewrite cached options')
    end)
    test('the header corner shows only a measured signal percentage', function()
        local mock = controller(); mock:tick()
        equal(mock.latest['MeterConnectionHeaderSignal:Text'], mock.latest['MeterConnectionSignal:Text'])
        mock.wifi.quality = -1; mock:tick()
        equal(mock.latest['MeterConnectionSignal:Text'], 'Unavailable')
        equal(mock.latest['MeterConnectionHeaderSignal:Text'], '--', 'only a percentage goes in the header')
    end)
    test('band is queried once per Wi-Fi connection and parsed from netsh output', function()
        local netsh = table.concat({
            'There are 2 interfaces on the system:', '',
            '    Name                   : Wi-Fi 2', '    SSID                   : Other net', '    BSSID                  : aa:bb:cc:dd:ee:ff',
            '    Band                   : 5 GHz', '    Channel                : 36', '',
            '    Name                   : Wi-Fi', '    State                  : connected', '    SSID                   : Synthetic WLAN',
            '    BSSID                  : 11:22:33:44:55:66', '    Radio type             : 802.11n',
            '    Band                   : 2.4 GHz', '    Channel                : 6'}, '\r\n')
        local mock = controller(); mock.bandOutput = netsh
        mock:tick()
        equal(mock.latest['MeterConnectionLine2:Text'], 'Wi-Fi 6 | Checking band...')
        equal(mock:count('!CommandMeasure'), 1)
        mock.environment.ApplyBand()
        equal(mock.latest['MeterConnectionLine2:Text'], 'Wi-Fi 6 | 2.4 GHz (6)')
        for _ = 1, 30 do mock:tick() end
        equal(mock:count('!CommandMeasure'), 1, 'no re-query while the SSID and protocol are unchanged')
        -- A new SSID (roam or reconnect) queries again.
        mock.wifi.ssid = 'Other net'; mock.bandOutput = netsh
        for _ = 1, 6 do mock:tick() end
        equal(mock:count('!CommandMeasure'), 2)
        mock.environment.ApplyBand()
        equal(mock.latest['MeterConnectionLine2:Text'], 'Wi-Fi 6 | 5 GHz (36)')
        -- Losing the connection blanks the line without launching anything.
        mock.wifi.ssid = ''
        for _ = 1, 6 do mock:tick() end
        equal(mock.latest['MeterConnectionLine2:Text'], 'Details unavailable'); equal(mock:count('!CommandMeasure'), 2)
    end)
    test('band reports unavailable instead of guessing when netsh has no band or no match', function()
        for _, output in ipairs({'', 'garbage', 'Name : Wi-Fi\r\nSSID : Synthetic WLAN\r\nRadio type : 802.11n',
            'Name : Wi-Fi\r\nSSID : Elsewhere\r\nBand : 5 GHz\r\nChannel : 36',
            'Name : Wi-Fi\r\nSSID : Synthetic WLAN\r\nBand : fast\r\nChannel : x'}) do
            local mock = controller(); mock.bandOutput = output
            mock:tick(); mock.environment.ApplyBand()
            equal(mock.latest['MeterConnectionLine2:Text'], 'Wi-Fi 6 | Band unavailable')
        end
    end)
    test('band line adds the channel in parentheses, and shows a lone channel when there is no Band line', function()
        local function line(output)
            local mock = controller(); mock.bandOutput = output
            mock:tick(); mock.environment.ApplyBand()
            return (mock.latest['MeterConnectionLine2:Text']:gsub('^Wi%-Fi 6 | ', ''))
        end
        equal(line('Name : Wi-Fi\r\nSSID : Synthetic WLAN\r\nBand : 2.4 GHz\r\nChannel : 9'), '2.4 GHz (9)')
        equal(line('Name : Wi-Fi\r\nSSID : Synthetic WLAN\r\nBand : 5 GHz\r\nChannel : 149'), '5 GHz (149)')
        equal(line('Name : Wi-Fi\r\nSSID : Synthetic WLAN\r\nBand : 6 GHz'), '6 GHz')
        equal(line('Name : Wi-Fi\r\nSSID : Synthetic WLAN\r\nChannel : 6'), 'Channel 6')
    end)
    test('wired and Wi-Fi-off states never query', function()
        local wired = controller(); wired.adapter = full()
        wired:tick()
        equal(wired.latest['MeterConnectionLine2:Text'], 'Wired'); equal(wired:count('!CommandMeasure'), 0)
        local off = controller({NetworkWiFiEnabled = '0'}); off:tick()
        equal(off:count('!CommandMeasure'), 0)
    end)
    test('band query is one hidden RunCommand started by the controller, with no timer', function()
        local run = sections(fixtures.moduleRoot .. '\\ConnectionMeasures.inc').MeasureConnectionBandRun
        truth(run, 'band measure missing')
        equal(run.Plugin, 'RunCommand'); equal(run.State, 'Hide'); equal(run.UpdateDivider, '-1')
        contains(run.Program, 'netsh.exe'); equal(run.Parameter, 'wlan show interfaces')
        contains(run.FinishAction, 'ApplyBand()')
    end)
    test('controller sanitizes text and clears unavailable signal while preserving real zero', function()
        local mock = controller()
        mock.adapter.alias = 'NIC #x# [!Quit]'; mock.adapter.description = 'Model #x# [!Quit]'; mock.wifi.ssid = 'SSID #x# [!Quit]'
        mock.wifi.quality = 0
        equal(mock:tick(), 1)
        equal(mock.latest['MeterConnectionSignal:Text'], '0%')
        contains(mock.latest['MeterConnectionSignalBar:Shape2'], 'Rectangle 0,0,0.000,3')
        for key, value in pairs(mock.latest) do
            if key:match(':Text$') then truth(not value:find('[%c#%[%]]'), 'unsanitized display ' .. key) end
        end
        mock.missing.MeasureConnectionWiFiSSID = true
        equal(mock:tick(), 0)
        equal(mock.latest['MeterConnectionSignal:Text'], '--')
        equal(mock.latest['MeterConnectionSignalBar:Shape2'], 'Line 0,0,0,0 | StrokeWidth 0')
        mock.adapter.status = -2
        mock:tick()
        equal(mock.latest['MeterConnectionIP:Text'], '--'); contains(mock.latest['MeterConnectionName:Text'], 'Model')
    end)
    test('signal fill follows scaled shared thickness without fabricating unknown quality', function()
        local mock = controller()
        for _, thickness in ipairs({1, 2.5, 6, 12}) do
            for _, scale in ipairs({0.75, 1, 2}) do
                mock.dimensions.SignalWidth = 188 * scale
                mock.dimensions.SignalHeight = math.max(1, math.floor(thickness * scale + 0.5))
                for _, quality in ipairs({0, 50, 100}) do
                    mock.wifi.quality = quality
                    equal(mock:tick(), 1)
                    local width, height = mock.latest['MeterConnectionSignalBar:Shape2']:match('^Rectangle 0,0,([%d.]+),([%d.]+) |')
                    equal(tonumber(width), mock.dimensions.SignalWidth * quality / 100)
                    equal(tonumber(height), mock.dimensions.SignalHeight)
                end
                mock.missing.MeasureConnectionWiFiSSID = true
                equal(mock:tick(), 0)
                equal(mock.latest['MeterConnectionSignalBar:Shape2'], 'Line 0,0,0,0 | StrokeWidth 0')
                mock.missing.MeasureConnectionWiFiSSID = nil
            end
        end
        equal(mock:count('!WriteKeyValue'), 0)
    end)
    test('adapter identity comes from the traffic bank, sampled on the connection bank ticks', function()
        local connection = sections(fixtures.moduleRoot .. '\\ConnectionMeasures.inc')
        local traffic = sections(fixtures.moduleRoot .. '\\Measures.inc')
        local controllerOptions = connection.MeasureConnectionController
        local bank = tonumber(controllerOptions.BankDivider)
        truth(bank and bank >= 1, 'controller must declare its SysInfo bank divider')
        for _, suffix in ipairs({'Alias', 'Description', 'Guid', 'Status', 'State'}) do
            equal(connection['MeasureConnection' .. suffix], nil, 'duplicated identity measure ' .. suffix .. ' returned')
            local source = traffic['MeasureNetwork' .. suffix]
            truth(source and source.Measure == 'SysInfo' and source.SysInfoData == '#NetworkInterface#'
                and source.UpdateDivider == '1', 'traffic identity measure ' .. suffix .. ' changed')
        end
        for name, options in pairs(connection) do
            if options.Measure == 'SysInfo' then
                equal(tonumber(options.UpdateDivider), bank, name .. ' must update on the controller bank ticks')
            end
        end
        local mock = controller()
        mock.dimensions.BankDivider = bank
        mock.environment.Initialize()
        mock:tick()
        equal(mock.latest['MeterConnectionName:Text'], 'Synthetic wireless')
        -- The traffic bank reports a renamed adapter between connection bank ticks.
        mock.adapter.description = 'Renamed adapter'
        mock.reads = {}
        for t = 1, bank - 1 do
            mock:tick()
            equal(mock.latest['MeterConnectionName:Text'], 'Synthetic wireless', 'identity changed between bank ticks')
        end
        equal(mock.reads.MeasureNetworkDescription, nil, 'identity was sampled off the bank ticks')
        mock:tick()
        equal(mock.latest['MeterConnectionName:Text'], 'Renamed adapter', 'identity must follow on the next bank tick')
        equal(mock.reads.MeasureNetworkDescription, 1)
    end)

    test('controller re-derives the view only on connection bank or Wi-Fi ticks', function()
        local connection = sections(fixtures.moduleRoot .. '\\ConnectionMeasures.inc')
        local options = connection.MeasureConnectionController
        local bank, radio = tonumber(options.BankDivider), tonumber(options.WiFiDivider)
        truth(radio and radio >= 1, 'controller must declare its Wi-Fi divider')
        for _, suffix in ipairs(wifiNames) do
            equal(tonumber(connection['MeasureConnectionWiFi' .. suffix].UpdateDivider), radio,
                'Wi-Fi ' .. suffix .. ' must update on the controller Wi-Fi ticks')
        end
        local function schedule(overrides, last)
            local mock = controller(overrides)
            mock.dimensions.BankDivider, mock.dimensions.WiFiDivider = bank, radio
            mock.environment.Initialize()
            local worked = {}
            for t = 0, last do
                mock.reads = {}
                local result = mock:tick()
                equal(result, mock.latest['MeterConnectionSignalBar:Shape2']:match('^Rectangle') and 1 or 0,
                    'skipped ticks must keep the measure value')
                if next(mock.reads) then worked[#worked + 1] = t end
            end
            return table.concat(worked, ','), mock
        end
        local ticks, mock = schedule(nil, 20)
        equal(ticks, '0,2,4,5,6,8,10,12,14,15,16,18,20')
        -- A Wi-Fi update between bank ticks still shows on its own tick (25).
        for _ = 21, 24 do mock:tick() end
        mock.wifi.quality = 30
        mock:tick()
        equal(mock.latest['MeterConnectionSignal:Text'], '30%')
        equal(schedule({NetworkWiFiEnabled = '0'}, 9), '0,2,4,6,8', 'disabled Wi-Fi adds no ticks')
        local everyTick = controller()
        for _ = 1, 3 do everyTick.reads = {}; everyTick:tick(); truth(next(everyTick.reads) ~= nil, 'default dividers run every tick') end
    end)

    test('controller shows link use for a wired adapter, only from accepted samples', function()
        local mock = controller(); mock.adapter = full(); mock.sampled = 0
        equal(mock:tick(), 0)
        equal(mock.latest['MeterConnectionSignalLabel:Text'], 'Link use'); equal(mock.latest['MeterConnectionSignal:Text'], '--')
        mock.sampled = 1
        equal(mock:tick(), 1)
        equal(mock.latest['MeterConnectionSignal:Text'], '3%'); equal(mock.latest['MeterConnectionHeaderSignal:Text'], '3%')
        contains(mock.latest['MeterConnectionSignalBar:Shape2'], 'Rectangle 0,0,5.640,3')
    end)
    test('controller keeps the Wi-Fi block after Wi-Fi drops with no usable adapter', function()
        local mock = controller(); mock:tick()
        mock.adapter = {guid = '0'}; mock.wifi.ssid = ''; mock:tick()
        equal(mock.latest['MeterConnectionLine1:Text'], 'Wi-Fi'); equal(mock.latest['MeterConnectionLine2:Text'], 'Not connected')
    end)
    local function icon(mock)
        local shown = {}
        for name in pairs(mock.visible) do shown[#shown + 1] = name:gsub('^MeterConnectionGlyph', '') end
        return table.concat(shown, ',')
    end
    test('controller shows exactly one connection icon and follows the signal level', function()
        local mock = controller()
        mock.wifi.quality = 90; mock:tick(); equal(icon(mock), 'Wifi')
        mock.wifi.quality = 40; mock:tick(); equal(icon(mock), 'WifiLow')
        mock.wifi.quality = 10; mock:tick(); equal(icon(mock), 'WifiZero')
        mock.wifi.quality = 60; mock:tick(); equal(icon(mock), 'WifiHigh')
        mock.adapter = full(); mock:tick(); equal(icon(mock), 'EthernetPort')
        mock.adapter = full({type = 53}); mock:tick(); equal(icon(mock), 'Network')
        local steady = controller({NetworkWiFiLevelIcon = '0'}); steady.wifi.quality = 10; steady:tick()
        equal(icon(steady), 'Wifi')
    end)
    test('losing Wi-Fi asks netsh once and shows a radio that is off', function()
        local mock = controller(); mock:tick(); mock.environment.ApplyBand()
        equal(mock:count('!CommandMeasure'), 1)
        mock.adapter.status, mock.adapter.state, mock.wifi.ssid = -1, -1, ''
        for _ = 1, 6 do mock:tick() end
        equal(mock:count('!CommandMeasure'), 2); equal(icon(mock), 'WifiCog')
        mock.bandOutput = 'Name : Wi-Fi\r\nRadio status : Hardware On\r\n                         Software Off'
        mock.environment.ApplyBand()
        equal(mock.latest['MeterConnectionLine2:Text'], 'Turned off'); equal(icon(mock), 'WifiOff')
        for _ = 1, 30 do mock:tick() end
        equal(mock:count('!CommandMeasure'), 2, 'no polling while Wi-Fi stays lost')
        mock.wifi.ssid = 'Synthetic WLAN(connecting...)'
        for _ = 1, 6 do mock:tick() end
        equal(mock.latest['MeterConnectionLine2:Text'], 'Pending'); equal(icon(mock), 'WifiCog')
        mock.wifi.ssid = ''
        for _ = 1, 6 do mock:tick() end
        equal(mock:count('!CommandMeasure'), 3, 'a failed join asks again')
    end)
    test('an answer that arrives after Wi-Fi changed is never read as the other one', function()
        local mock = controller(); mock:tick()
        equal(mock:count('!CommandMeasure'), 1)
        mock.adapter.status, mock.adapter.state, mock.wifi.ssid = -1, -1, ''
        for _ = 1, 6 do mock:tick() end
        equal(mock:count('!CommandMeasure'), 1, 'the radio question waits for the running query')
        mock.bandOutput = 'Name : Wi-Fi\r\nRadio status : Hardware On\r\n                         Software Off'
        mock.environment.ApplyBand()
        equal(mock.latest['MeterConnectionLine2:Text'], 'Not connected', 'stale band output is not the radio answer')
        equal(mock:count('!CommandMeasure'), 2, 'then the radio is asked')
        mock.environment.ApplyBand()
        equal(mock.latest['MeterConnectionLine2:Text'], 'Turned off')
    end)
    test('a query that never answers is given up after ten ticks', function()
        local mock = controller(); mock:tick()
        mock.adapter.status, mock.adapter.state, mock.wifi.ssid = -1, -1, ''
        for _ = 1, 20 do mock:tick() end
        equal(mock:count('!CommandMeasure'), 2)
    end)
    test('Wi-Fi queries off never ask netsh, connected or lost', function()
        local mock = controller({NetworkWiFiEnabled = '0'}); mock:tick()
        mock.adapter.status = -1; mock:tick(); mock:tick()
        equal(mock:count('!CommandMeasure'), 0)
    end)
    test('metadata controller has no companion width output or persistence action', function()
        local mock = controller({NetworkConnectionColumns = '2'})
        equal(rawget(mock.environment, 'ToggleWidth'), nil)
        mock:tick()
        equal(mock.latest['MeterConnectionWidth:Text'], nil)
        equal(mock:count('!WriteKeyValue'), 0); equal(mock:count('!Refresh'), 0)
    end)
    -- Outside lookups: a mock skin, no network.
    local answer = '{"ip":"203.0.113.7","success":true,"connection":{"asn":64500,"org":"Org","isp":"Example Net","domain":"example.net"}}'
    local function outside(variables)
        local mock = {latest = {}, commands = {}, enabled = false, values = {
            MeasureConnectionInternet = 1, MeasureNetworkGuid = '{guid-a}', MeasureConnectionGateway = '192.0.2.1',
            MeasureConnectionWiFiSSID = 'Synthetic WLAN', MeasureNetworkPublicIP = answer, MeasureNetworkPing = 12}}
        local skin = {}
        function skin:GetVariable(key, default) return (variables or {})[key] or default end
        function skin:GetMeasure(name)
            if mock.values[name] == nil then return nil end
            return {GetValue = function() return mock.values[name] end, GetStringValue = function() return mock.values[name] end}
        end
        function skin:Bang(bang, a, b, c)
            if bang == '!SetOption' then mock.latest[a .. ':' .. b] = c
            elseif bang == '!CommandMeasure' then
                truth(a == 'MeasureNetworkPublicIP' and b == 'Update', 'unexpected command'); mock.commands[#mock.commands + 1] = a
            elseif bang == '!EnableMeasure' or bang == '!DisableMeasure' then
                truth(a == 'MeasureNetworkPublicIP', 'unexpected measure toggle'); mock.enabled = bang == '!EnableMeasure'
            elseif bang == '!UpdateMeasure' then truth(a == 'MeasureNetworkPublicIP', 'unexpected update')
            elseif bang == '!HideMeter' then truth(a == 'MeterConnectionPublicIPFull', 'unexpected hide')
            else error('unexpected side effect: ' .. bang) end
        end
        local self = {}
        function self:GetOption() return fixtures.moduleRoot .. '\\Core.lua' end
        local env = setmetatable({SKIN = skin, SELF = self}, {__index = _G})
        local chunk = assert(loadfile(fixtures.moduleRoot .. '\\Outside.lua'))
        setfenv(chunk, env); chunk(); env.Initialize()
        mock.env = env
        function mock:tick(n) for _ = 1, n or 1 do env.Update() end end
        function mock:row(name) return self.latest['MeterConnection' .. name .. ':Text'] end
        return mock
    end
    test('lookups ask once, after the connection has settled, and never on a timer', function()
        local mock = outside(); mock:tick(2)
        equal(#mock.commands, 0); equal(mock:row('PublicIP'), '--')
        mock:tick(); equal(#mock.commands, 1); truth(mock.enabled)
        mock.env.PublicReady(); truth(not mock.enabled)
        mock.env.PingDone(); mock:tick()
        equal(mock:row('PublicIP'), '203.0.113.7'); equal(mock:row('Provider'), 'Example Net'); equal(mock:row('Ping'), '12 ms')
        equal(mock.latest['MeterConnectionPublicIP:MouseOverAction'], '', 'a short address needs no hover')
        mock:tick(300); equal(#mock.commands, 1)
    end)
    test('a new adapter, gateway or network clears the old answer and asks again', function()
        for _, field in ipairs({'MeasureNetworkGuid', 'MeasureConnectionGateway', 'MeasureConnectionWiFiSSID'}) do
            local mock = outside(); mock:tick(3); mock.env.PublicReady()
            mock.values[field] = 'changed'; mock:tick()
            equal(mock:row('PublicIP'), '--', field); equal(mock:row('Provider'), '--', field)
            mock:tick(2); equal(#mock.commands, 2, field)
        end
    end)
    test('an answer for the previous connection is dropped', function()
        local mock = outside(); mock:tick(3)
        mock.values.MeasureConnectionGateway = '198.51.100.1'; mock:tick(5)
        equal(#mock.commands, 1, 'one request at a time')
        mock.env.PublicReady(); equal(mock:row('PublicIP'), '--')
        mock:tick(); equal(#mock.commands, 2)
    end)
    test('offline rows read --, and the internet returning asks again', function()
        local mock = outside(); mock:tick(3); mock.env.PublicReady()
        mock.values.MeasureConnectionInternet = -1; mock:tick()
        for _, name in ipairs({'PublicIP', 'Provider', 'Ping'}) do equal(mock:row(name), '--', name) end
        equal(mock.latest['MeterConnectionPublicIPFull:Text'], '')
        mock.values.MeasureConnectionInternet = 1; mock:tick(3); equal(#mock.commands, 2)
    end)
    test('a failed or unreadable answer reads -- and is not retried', function()
        local mock = outside(); mock:tick(3); mock.env.PublicFailed(); mock:tick(100)
        equal(#mock.commands, 1); equal(mock:row('PublicIP'), '--')
        for _, body in ipairs({'', '<html>429</html>', '{"ip":"203.0.113.7","success":false}', '{"ip":"[x]","connection":{"isp":""}}'}) do
            local bad = outside(); bad.values.MeasureNetworkPublicIP = body; bad:tick(3); bad.env.PublicReady()
            equal(bad:row('PublicIP'), '--', body); equal(bad:row('Provider'), '--', body)
        end
    end)
    test('provider text is decoded and can carry no Rainmeter syntax', function()
        local mock = outside()
        mock.values.MeasureNetworkPublicIP = '{"ip":"2001:db8::1","connection":{"isp":"A \\"B\\" \\/ [!Quit] #C#"}}'
        mock:tick(3); mock.env.PublicReady()
        equal(mock:row('PublicIP'), '2001:db8::1'); equal(mock:row('Provider'), 'A "B" /  !Quit   C ')
    end)
    test('a long IPv6 address shows whole on hover, on two lines', function()
        local address = '2001:0db8:85a3:0000:0000:8a2e:0370:7334'
        local mock = outside(); mock.values.MeasureNetworkPublicIP = '{"ip":"' .. address .. '"}'
        mock:tick(3); mock.env.PublicReady()
        local full = mock.latest['MeterConnectionPublicIPFull:Text']
        equal((full:gsub('\n', '')), address); truth(full:find(':\n', 1, true), 'breaks after a colon')
        truth(mock.latest['MeterConnectionPublicIP:MouseOverAction']:find('!ShowMeter MeterConnectionPublicIPFull', 1, true))
    end)
    test('a ping without a reply reads --, and only a whole interval of 1 to 3600 is used', function()
        local mock = outside(); mock:tick(); equal(mock:row('Ping'), '--', 'no reply yet')
        for value, text in pairs({[-1] = '--', [0] = '<1 ms', [0.4] = '<1 ms', [12] = '12 ms'}) do
            mock.values.MeasureNetworkPing = value; mock.env.PingDone(); mock:tick()
            equal(mock:row('Ping'), text, value)
        end
        mock.values.MeasureConnectionGateway = 'changed'; mock:tick()
        equal(mock:row('Ping'), '--', 'the old reading goes with the old connection')
        mock.env.PingDone(); mock.values.MeasureConnectionInternet = -1; mock:tick()
        mock.values.MeasureConnectionInternet = 1; mock:tick()
        equal(mock:row('Ping'), '--', 'and on coming back online')
        for raw, used in pairs({['1'] = '1', ['3600'] = '3600', ['45'] = '45', ['0'] = '30', ['3601'] = '30', ['1.5'] = '30', ['x'] = '30'}) do
            equal(outside({NetworkPingSeconds = raw}).latest['MeasureNetworkPing:UpdateRate'], used, raw)
        end
    end)
    test('lookups off adds no measure, request or ping', function()
        local function read(name) local f = assert(io.open(fixtures.moduleRoot .. '\\' .. name, 'rb')); local s = f:read('*a'); f:close(); return s end
        truth(not read('Outside0.inc'):find('[', 1, true), 'Off include must define no section')
        local on = read('Outside1.inc')
        truth(on:find('URL=https://ipwho.is/', 1, true)); truth(on:find('DestAddress=1.1.1.1', 1, true))
        truth(on:find('\nFlags=ForceReload|NoCacheWrite|NoCookies\r?\n'), 'the answer must not reach the disk cache')
    end)
    test('Network.ini defaults the new keys before the user include and includes the Outside file', function()
        local f = assert(io.open(fixtures.moduleRoot .. '\\..\\..\\..\\Network\\Network.ini', 'rb'))
        local ini = '\n' .. f:read('*a'):gsub('\r', ''); f:close()
        local user = assert(ini:find('\n@Include%d+=#@#User\\Network%.inc\n'), 'user include')
        for _, line in ipairs({'NetworkOutsideLookups=0', 'NetworkPingSeconds=30', 'NetworkWiFiLevelIcon=1'}) do
            local at = ini:find('\n' .. line .. '\n', 1, true)
            truth(at and at < user, line .. ' must be set before the user include')
        end
        truth(ini:find('\n@Include%d+=#@#Modules\\Network\\Outside#NetworkOutsideLookups#%.inc\n'), 'Outside include')
    end)
    report[#report + 1] = string.format('SUMMARY: %d passed, %d failed', passed, failed)
    return table.concat(report, '\n') .. '\n'
end

return Suite
