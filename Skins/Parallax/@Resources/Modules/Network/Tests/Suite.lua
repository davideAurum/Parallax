-- Original Parallax tests. Fixtures are synthetic inputs, never displayed as telemetry.
local Suite = {}

function Suite.run(Core, fixtures)
    local passed, failed, report = 0, 0, {}
    local function equal(actual, expected, detail)
        if actual ~= expected then error((detail or 'value') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual), 2) end
    end
    local function truth(value, detail)
        if not value then error(detail or 'expected true', 2) end
    end
    local function near(actual, expected, tolerance)
        truth(type(actual) == 'number' and math.abs(actual - expected) <= tolerance,
            'expected ' .. tostring(expected) .. ' +/- ' .. tolerance .. ', got ' .. tostring(actual))
    end
    local function contains(actual, expected)
        truth(tostring(actual):find(expected, 1, true), 'expected ' .. tostring(actual) .. ' to contain ' .. expected)
    end
    local function test(name, body)
        local ok, err = pcall(body)
        if ok then
            passed = passed + 1
            report[#report + 1] = 'PASS: ' .. name
        else
            failed = failed + 1
            report[#report + 1] = 'FAIL: ' .. name .. ': ' .. tostring(err)
        end
    end
    local guid = '{01234567-89AB-CDEF-0123-456789ABCDEF}'
    local secondGuid = '{FEDCBA98-7654-3210-FEDC-BA9876543210}'
    local function input(overrides)
        local value = { selector = 'Best', alias = 'Ethernet', description = 'Test adapter', guid = guid,
            status = 1, state = 1, inbound = 8000000, outbound = 8000 }
        for key, replacement in pairs(overrides or {}) do value[key] = replacement end
        return value
    end
    local function ready(overrides)
        local model, sample = Core.new(), input(overrides)
        Core.step(model, sample, 100)
        Core.step(model, sample, 101)
        local result = Core.step(model, sample, 102)
        truth(result.valid, 'fixture failed to reach valid sampling')
        return model, sample
    end
    local sectionBodies
    local function read(path)
        local file = assert(io.open(path, 'rb'))
        local data = assert(file:read('*a'))
        assert(file:close())
        return data
    end

    test('Best and exact named selectors resolve verified GUIDs', function()
        truth(Core.identity(input()))
        truth(Core.identity(input({selector = 'ethernet'})))
        truth(Core.identity(input({selector = 'TEST ADAPTER'})))
        truth(Core.identity(input({selector = '23'})))
    end)
    test('invalid named selector rejects a provider Best fallback', function()
        local id, message = Core.identity(input({selector = 'Missing adapter'}))
        equal(id, nil)
        contains(message, 'not found')
    end)
    test('zero, empty, negative, fractional, and overflowing indexes fail', function()
        for _, selector in ipairs({'', ' ', '0', '00', '-1', '1.5', '2147483648', '4294967296'}) do
            equal(Core.identity(input({selector = selector})), nil, selector)
        end
    end)
    test('numeric-like non-digit selectors cannot bypass exact identity match', function()
        for _, selector in ipairs({'1e1', '+1', '1.0', '0x10'}) do
            equal(Core.identity(input({selector = selector})), nil, selector)
        end
    end)
    test('missing and null GUIDs reject native aggregate or numeric fallback', function()
        for _, missing in ipairs({'', '0', '0.0', 'Unknown', '{00000000-0000-0000-0000-000000000000}'}) do
            equal(Core.identity(input({guid = missing})), nil, missing)
        end
        equal(Core.identity(input({selector = '99999', guid = '0'})), nil)
    end)
    test('malformed GUIDs cannot establish identity', function()
        for _, malformed in ipairs({'{01234567-89AB-CDEF-0123-456789ABCDEZ}',
            '{01234567-89AB-CDEF-0123-456789ABCDEF',
            '{{01234567-89AB-CDEF-0123-456789ABCDEF}}',
            '0123{4567-89AB-CDEF-0123-456789ABCDEF}'}) do
            equal(Core.identity(input({guid = malformed})), nil, malformed)
        end
    end)
    test('startup discards two samples before showing valid idle zero', function()
        local model, sample = Core.new(), input({inbound = 0, outbound = 0})
        equal(Core.step(model, sample, 1).valid, false)
        equal(#model.history, 0)
        equal(Core.step(model, sample, 2).valid, false)
        equal(Core.step(model, sample, 3).valid, true)
        equal(#model.history, 1)
        equal(model.history[1][1], 0)
    end)
    test('operational status mapping retains explicit unavailable states', function()
        local expected = { [-3] = 'Adapter not present', [-2] = 'Lower layer down', [-1] = 'Adapter down',
            [0] = 'Adapter status unknown', [2] = 'Adapter dormant', [3] = 'Adapter testing', [9] = 'Adapter unavailable' }
        for status, label in pairs(expected) do
            local model = ready()
            local result = Core.step(model, input({status = status}), 103)
            equal(result.valid, false)
            equal(result.state, label)
            equal(#model.history, 0)
        end
    end)
    test('media disconnect overrides operational Up and clears history', function()
        local model = ready()
        local result = Core.step(model, input({state = -1}), 103)
        equal(result.state, 'Adapter disconnected')
        equal(result.valid, false)
        equal(#model.history, 0)
    end)
    test('GUID switch clears old adapter data and warms up', function()
        local model = ready()
        local nextInput = input({guid = secondGuid, inbound = 9e12})
        equal(Core.step(model, nextInput, 103).valid, false)
        equal(#model.history, 0)
        equal(Core.step(model, nextInput, 104).valid, false)
        nextInput.inbound = 42
        truth(Core.step(model, nextInput, 105).valid)
        equal(#model.history, 1)
        equal(model.history[1][1], 42)
    end)
    test('same-GUID reconnect discards counter transition samples', function()
        local model, sample = ready()
        Core.step(model, input({state = -1}), 103)
        equal(Core.step(model, sample, 104).valid, false)
        equal(Core.step(model, sample, 105).valid, false)
        truth(Core.step(model, sample, 106).valid)
        equal(#model.history, 1)
    end)
    test('adapter disappearance and later return clears and warms up', function()
        local model, sample = ready()
        local unavailable = Core.step(model, input({guid = '0'}), 103)
        equal(unavailable.state, 'Adapter unavailable')
        equal(#model.history, 0)
        equal(Core.step(model, sample, 104).valid, false)
        equal(Core.step(model, sample, 105).valid, false)
        truth(Core.step(model, sample, 106).valid)
    end)
    test('resume and nonadvancing clocks reset history and sampling', function()
        for _, now in ipairs({110, 102, 101}) do
            local model, sample = ready()
            equal(Core.step(model, sample, now).valid, false)
            equal(#model.history, 0)
            equal(Core.step(model, sample, now + 1).valid, false)
            truth(Core.step(model, sample, now + 2).valid)
        end
    end)
    test('an idle pause (no step for minutes) shows sampling for two ticks and restarts history', function()
        -- Global Settings Idle pause stops this controller; NetIn/NetOut then
        -- report bytes accumulated over the whole pause on their first update.
        -- The >3 s gap must discard those two transition samples, honestly.
        for _, pause in ipairs({4, 300, 1800}) do
            local model, sample = ready()
            truth(#model.history > 0, 'history before the pause')
            local first = Core.step(model, sample, 102 + pause)
            equal(first.valid, false)
            equal(first.state, 'Adapter up / sampling...')
            equal(#model.history, 0, 'history restarts after a ' .. pause .. ' s pause')
            local second = Core.step(model, sample, 103 + pause)
            equal(second.valid, false)
            equal(second.state, 'Adapter up / sampling...')
            truth(Core.step(model, sample, 104 + pause).valid, 'valid again on the third tick after a ' .. pause .. ' s pause')
        end
        local model, sample = ready()
        truth(Core.step(model, sample, 105).valid, 'a 3 s step is not a gap')
    end)
    test('invalid numeric samples stay unavailable instead of measured zero', function()
        for _, invalid in ipairs({-1, math.huge, -math.huge, 0/0}) do
            local model = ready()
            local result = Core.step(model, input({inbound = invalid}), 103)
            equal(result.state, 'Sample unavailable')
            equal(result.valid, false)
            equal(#model.history, 0)
        end
        local model = ready()
        local sample = input(); sample.outbound = nil
        equal(Core.step(model, sample, 103).valid, false)
    end)
    test('history is capped at sixty real directional samples', function()
        local model, sample = ready()
        for i = 1, 100 do
            sample.inbound, sample.outbound = i, i * 2
            truth(Core.step(model, sample, 102 + i).valid)
        end
        equal(#model.history, 60)
        equal(model.history[1][1], 41)
        equal(model.history[60][2], 200)
    end)
    test('decimal bits and decimal bytes have exact independent conversions', function()
        equal(Core.rate(8000000, 'bits'), '8.0 Mbit/s')
        equal(Core.rate(8000000, 'bytes'), '1.0 MB/s')
        equal(Core.rate(8000, 'bytes'), '1.0 KB/s')
        equal(Core.rate(8, 'bytes'), '1.0 B/s')
        equal(Core.rate(0, 'bits'), '0.0 bit/s')
        equal(Core.rate(-1, 'bits'), '--')
        equal(Core.rate(math.huge, 'bits'), '--')
        equal(Core.rate(1000, 'invalid'), 'Check units')
    end)
    test('graph ceiling validates finite positive decimal megabits', function()
        equal(Core.ceiling('100'), 100000000)
        equal(Core.ceiling('0.5'), 500000)
        for _, invalid in ipairs({'', 'abc', '0', '-1', '1e309'}) do equal(Core.ceiling(invalid), nil) end
    end)
    test('auto scale rounds the window peak up to a 1-2-5 step with headroom and a quiet-link floor', function()
        local function scale(peaks, units)
            local history = {}
            for i, p in ipairs(peaks) do history[i] = p end
            return Core.autoCeiling(history, units)
        end
        equal(scale({}, 'bits'), 1000000); equal(scale({{0, 0}}, 'bits'), 1000000)
        equal(scale({{900000, 0}}, 'bits'), 1000000)       -- 0.99 Mbit/s still fits the floor
        equal(scale({{950000, 0}}, 'bits'), 2000000)       -- 1.045 Mbit/s with 10% headroom
        equal(scale({{3000000, 0}}, 'bits'), 5000000)
        equal(scale({{5000000, 0}}, 'bits'), 10000000)      -- exactly 5 leaves no headroom, so step up
        equal(scale({{0, 40000000}}, 'bits'), 50000000)     -- either direction sets the axis
        equal(scale({{800000000, 200000000}}, 'bits'), 1000000000)
        equal(scale({{0, 0}}, 'bytes'), 800000)             -- 100 KB/s floor, in bit/s
        equal(scale({{1600000, 0}}, 'bytes'), 4000000)      -- 200 KB/s peak -> 500 KB/s step
        equal(scale({{0, 1e12}}, 'bits') / 1e12, 2)         -- very large peaks keep stepping
        equal(scale({{0/0, math.huge}}, 'bits'), 1000000)   -- non-finite samples are ignored
    end)
    test('empty and singleton graphs do not invent a predecessor', function()
        local empty, clipped = Core.path({}, 1, 100, 188, 42, 1)
        equal(empty, '1,1 | LineTo 1,1'); equal(clipped, false)
        local single = Core.path({{0, 100}}, 1, 100, 188, 42, 1)
        equal(single, '186.000,40.000 | LineTo 186.000,40.000')
        equal(Core.path({{5, 5}}, 1, nil, 188, 42, 1), '1,1 | LineTo 1,1')
    end)
    test('graph clips only its path and preserves original directional data', function()
        local history = {{0, 200}, {50, 0}, {200, 100}}
        local inbound, clipped = Core.path(history, 1, 100, 188, 42, 1)
        truth(clipped)
        contains(inbound, '186.000,2.000')
        equal(history[3][1], 200)
        local outbound, outClipped = Core.path(history, 2, 1000, 188, 42, 1)
        equal(outClipped, false)
        truth(inbound ~= outbound)
    end)
    test('full history path remains inside graph at every suite scale', function()
        for _, scale in ipairs({0.75, 1, 1.25, 1.5, 2}) do
            for _, columnWidth in ipairs({180, 200, 240, 280, 320}) do
                for _, columns in ipairs({1, 2}) do
                    local gap = 2 * math.floor(8 * scale / 2 + 0.5)
                    local width = columns * (math.floor(columnWidth * scale + 0.5) + gap) - gap - 2 * math.floor(6 * scale + 0.5)
                    local history = {}
                    for i = 1, 60 do history[i] = {i * 4, 60 - i} end
                    local path = Core.path(history, 1, 100, width, 42 * scale, scale)
                    local count = 0
                    for xs, ys in path:gmatch('([%d%.]+),([%d%.]+)') do
                        local x, y = tonumber(xs), tonumber(ys)
                        truth(x >= 2 * scale - 0.001 and x <= width - 2 * scale + 0.001)
                        truth(y >= 2 * scale - 0.001 and y <= 40 * scale + 0.001)
                        count = count + 1
                    end
                    equal(count, 60)
                end
            end
        end
    end)
    test('adapter text neutralizes Rainmeter action and variable delimiters', function()
        local safe = Core.safe('NIC [!Quit] #CURRENTCONFIG#\nnext')
        truth(not safe:find('[%c#%[%]]'))
        contains(safe, 'NIC')
    end)

    local meterNames, measureNames = {}, {}
    for name in ('\n' .. read(fixtures.moduleRoot .. '\\Meters.inc')):gmatch('\n%s*%[([^%]\r\n]+)%]') do meterNames[name] = true end
    for name in ('\n' .. read(fixtures.moduleRoot .. '\\Measures.inc')):gmatch('\n%s*%[([^%]\r\n]+)%]') do measureNames[name] = true end
    local function controller()
        local mock = {now = 200, calls = {}, latest = {}, sample = input(), missing = {},
            variables = { NetworkInterface = 'Best', NetworkUnits = 'bits', Columns = '1',
                NetworkInCeilingMbps = '100', NetworkOutCeilingMbps = '25',
                NetworkInColor = '240,225,40', NetworkOutColor = '100,230,90',
                ['@'] = 'C:\\ParallaxTest\\@Resources\\' }}
        local names = {Alias = 'alias', Description = 'description', Guid = 'guid', Status = 'status',
            State = 'state', In = 'inbound', Out = 'outbound'}
        local skin = {}
        function skin:GetVariable(key, default) return mock.variables[key] or default end
        mock.output = ''
        function skin:GetMeasure(name)
            truth(measureNames[name], 'unknown controller measure: ' .. name)
            if name == 'MeasureNetworkSpeedRun' then
                return {GetStringValue = function() return mock.output end,
                    GetValue = function() return mock.read end}
            end
            if mock.missing[name] then return nil end
            local key = assert(names[name:match('^MeasureNetwork(.+)$')], name)
            return {GetValue = function() return mock.sample[key] end,
                GetStringValue = function() return mock.sample[key] end}
        end
        function skin:Bang(bang, ...)
            local args = {...}; mock.calls[#mock.calls + 1] = {bang = bang, args = args}
            if bang == '!SetOption' and args[1] == 'MeasureNetworkSpeedRun' then
                mock.latest[args[1] .. ':' .. args[2]] = args[3]
            elseif bang == '!SetOption' then
                truth(meterNames[args[1]], 'unknown controller meter: ' .. tostring(args[1]))
                mock.latest[args[1] .. ':' .. args[2]] = args[3]
            elseif bang == '!SetVariable' then
                mock.variables[args[1]] = args[2]
            elseif bang ~= '!WriteKeyValue' and bang ~= '!Refresh' then
                error('unexpected controller side effect: ' .. bang)
            end
        end
        local self = {}
        function self:GetOption(key)
            equal(key, 'CoreFile')
            return fixtures.moduleRoot .. '\\Core.lua'
        end
        function self:GetNumberOption(key, default)
            return ({GraphWidth = 188, GraphHeight = 48, GraphScale = 1})[key] or default
        end
        -- Writes go to memory: path -> contents.
        mock.files, mock.opens = {}, 0
        local mockIO = {}
        function mockIO.open(path, mode)
            mock.opens = mock.opens + 1
            equal(mode, 'ab', 'the history is only ever appended to')
            if mock.failOpen then return nil, 'locked' end
            return {
                seek = function() return #(mock.files[path] or '') end,
                write = function(_, data) mock.files[path] = (mock.files[path] or '') .. data; return true end,
                close = function() return true end,
            }
        end
        local clock = {time = function() return mock.now end, date = function() return '2030-01-02 03:04:05' end}
        local env = setmetatable({SKIN = skin, SELF = self, io = mockIO, os = clock}, {__index = _G})
        local chunk = assert(loadfile(fixtures.moduleRoot .. '\\Network.lua'))
        setfenv(chunk, env); chunk(); env.Initialize()
        function mock:tick()
            local value = env.Update(); self.now = self.now + 1; return value
        end
        function mock:count(bang)
            local n = 0; for _, call in ipairs(self.calls) do if call.bang == bang then n = n + 1 end end; return n
        end
        mock.environment = env
        return mock
    end
    test('controller targets real sections and does not write during polling', function()
        local mock = controller()
        equal(mock:tick(), 0); equal(mock:tick(), 0); equal(mock:tick(), 1)
        equal(mock.latest['MeterNetworkInRate:Text'], '8.0 Mbit/s')
        for i = 1, 65 do mock:tick() end
        contains(mock.latest['MeterNetworkInGraph:Shape2'], 'Stroke Color 240,225,40')
        contains(mock.latest['MeterNetworkOutGraph:Shape2'], 'Stroke Color 100,230,90')
        equal(mock:count('!WriteKeyValue'), 0)
        equal(mock:count('!SetVariable'), 0)
        equal(mock:count('!Refresh'), 0)
        for key in pairs(mock.latest) do truth(not key:match(':ToolTipText$'), 'controller set a tooltip: ' .. key) end
    end)
    test('traffic controller leaves adapter display to metadata and reports invalid fallback', function()
        local mock = controller()
        mock.sample.alias = 'NIC [!Quit] #CURRENTCONFIG#'
        mock:tick()
        equal(mock.latest['MeterNetworkAdapter:Text'], nil)
        equal(mock.latest['MeterNetworkAdapter:ToolTipText'], nil)
        mock.variables.NetworkInterface = 'Not found'
        mock:tick()
        equal(mock.latest['MeterNetworkInRate:Text'], '--')
    end)
    test('controller tolerates absent native measures without showing zero', function()
        local mock = controller(); mock.missing.MeasureNetworkGuid = true
        mock:tick()
        equal(mock.latest['MeterNetworkOutRate:Text'], '--')
    end)
    test('controller units errors remain explicit and a single history draws one trace per direction', function()
        local mock = controller()
        mock.variables.NetworkUnits = 'invalid'
        mock:tick(); mock:tick(); mock:tick()
        equal(mock.latest['MeterNetworkInRate:Text'], 'Check units')
        equal(mock.latest['MeterNetworkInGraph:Shape2'], 'Line 1,1,1,1 | StrokeWidth 0')
        equal(mock.latest['MeterNetworkOutGraph:Shape2'], 'Line 1,1,1,1 | StrokeWidth 0')
    end)
    test('both directions share one auto scale that follows the window and ignores saved ceilings', function()
        -- The scale is not printed, so read it from where the newest IN sample lands: 4 px inset,
        -- 44 px plot height (48 px graph), y = 2 + 44 * (1 - sample / ceiling).
        local function lastY(mock) return tonumber(mock.latest['MeterNetworkInGraph:History']:match(',([%d.]+)$')) end
        local mock = controller()   -- fixture saves ceilings of 100 and 25 Mbit/s; they no longer apply
        for _ = 1, 3 do mock:tick() end
        -- 8 Mbit/s in: the next 1-2-5 step above peak + 10% is 10 Mbit/s, so the sample sits at 80%.
        near(lastY(mock), 2 + 44 * 0.2, 0.01)
        mock.sample.inbound = 40000000; mock.sample.outbound = 0
        mock:tick()
        near(lastY(mock), 2 + 44 * 0.2, 0.01)    -- 40 Mbit/s against a 50 Mbit/s axis: the axis followed the peak
        mock.variables.NetworkUnits = 'bytes'; mock:tick()
        near(lastY(mock), 2 + 44 * 0.5, 0.01)    -- 5 MB/s against 10 MB/s: steps follow the display units
        equal(mock.latest['MeterNetworkScale:Text'], nil, 'the scale is not printed')
    end)
    test('meter is fixed at one column: no width toggle, gear opens Network settings', function()
        local mock = controller()
        equal(rawget(mock.environment, 'ToggleWidth'), nil)
        mock:tick()
        equal(mock.latest['MeterNetworkWidth:Text'], nil)
        local meters = read(fixtures.moduleRoot .. '\\Meters.inc')
        assert(not meters:find('[MeterNetworkWidth]', 1, true), 'width toggle meter remains')
        local gear = meters:match('%[MeterNetworkOptions%]\r?\n(.-)\r?\n%[') or meters:match('%[MeterNetworkOptions%]\r?\n(.*)')
        assert(gear and gear:find('ActivateConfig "Parallax\\Network\\Settings"', 1, true), 'gear does not open Network settings')
    end)

    sectionBodies = function(path)
        local result, current = {}, nil
        for line in (read(path) .. '\n'):gmatch('([^\r\n]*)\r?\n') do
            local name = line:match('^%[([^%]]+)%]$')
            if name then current = name; result[name] = ''
            elseif current then result[current] = result[current] .. line .. '\n' end
        end
        return result
    end

    test('header reads Network Meter with no units button; the gear shows on hover in the signal value\'s spot', function()
        local mock = controller()
        equal(rawget(mock.environment, 'ToggleUnits'), nil)
        mock:tick()
        equal(mock.latest['MeterNetworkUnits:Text'], nil)
        local meters = sectionBodies(fixtures.moduleRoot .. '\\Meters.inc')
        truth(meters.MeterNetworkUnits == nil, 'units button meter remains')
        truth(meters.MeterNetworkTitle:find('Text=Network Meter', 1, true), 'title is not Network Meter')
        truth(meters.MeterNetworkOptions:find('Hidden=1', 1, true), 'gear must start hidden')
        local value = sectionBodies(fixtures.moduleRoot .. '\\ConnectionMeters.inc').MeterConnectionHeaderSignal
        truth(value and value:find('StringAlign=RightCenter', 1, true), 'header signal value missing')
        truth(not value:find('Hidden=1', 1, true), 'header signal value must start shown')
        local ini = read(fixtures.moduleRoot .. '\\..\\..\\..\\Network\\Network.ini')
        contains(ini, 'MouseOverAction=[!HideMeter MeterConnectionHeaderSignal][!ShowMeter MeterNetworkOptions]')
        contains(ini, 'MouseLeaveAction=[!HideMeter MeterNetworkOptions][!ShowMeter MeterConnectionHeaderSignal]#ParallaxIdleHoverAction#')
        contains(ini, 'ParallaxIdleHoverSwap=MeterNetworkOptions|MeterConnectionHeaderSignal')
    end)

    test('graph and signal shapes rebuild only when a controller changes them', function()
        -- Each controller !SetOption forces one re-read; DynamicVariables=1
        -- would also rebuild the shapes on every unchanged update.
        local traffic = sectionBodies(fixtures.moduleRoot .. '\\Meters.inc')
        local connection = sectionBodies(fixtures.moduleRoot .. '\\ConnectionMeters.inc')
        for _, pair in ipairs({{traffic, 'MeterNetworkInGraph'}, {traffic, 'MeterNetworkOutGraph'}, {connection, 'MeterConnectionSignalBar'}}) do
            local body = pair[1][pair[2]]
            truth(body and body:find('Meter=Shape', 1, true), pair[2] .. ' missing')
            truth(not body:find('DynamicVariables', 1, true), pair[2] .. ' must not re-read every update')
            truth(not body:find('UpdateDivider', 1, true), pair[2] .. ' must keep the default divider so !SetOption applies')
        end
    end)

    test('static labels never update after load and no controller writes to them', function()
        local traffic = sectionBodies(fixtures.moduleRoot .. '\\Meters.inc')
        local connection = sectionBodies(fixtures.moduleRoot .. '\\ConnectionMeters.inc')
        local idle = {}
        for _, name in ipairs({'MeterNetworkTitle', 'MeterNetworkInCaret', 'MeterNetworkOutCaret'}) do
            truth(traffic[name]:find('\nUpdateDivider=-1\n', 1, true) or traffic[name]:find('^UpdateDivider=-1\n'), name .. ' must idle')
            idle[name] = true
        end
        truth(connection.StyleConnectionLabel:find('UpdateDivider=-1', 1, true), 'connection labels must idle')
        local styled = 0
        for name, body in pairs(connection) do
            if body:find('StyleConnectionLabel', 1, true) then
                truth(name:match('Label$') and body:find('Meter=String', 1, true), name .. ' is not a static label')
                idle[name] = true; styled = styled + 1
            end
        end
        equal(styled, 8, 'eight static connection row labels')
        -- No controller path may need these meters to apply a later !SetOption.
        local mock = controller()
        for _ = 1, 5 do mock:tick() end
        mock.variables.NetworkInterface = 'Not found'; mock:tick()
        for _, call in ipairs(mock.calls) do truth(not idle[call.args[1]], 'traffic controller wrote to static ' .. tostring(call.args[1])) end
        for _, script in ipairs({'Network.lua', 'Connection.lua'}) do
            local source = read(fixtures.moduleRoot .. '\\' .. script)
            for name in pairs(idle) do
                local suffix = name:gsub('^MeterNetwork', ''):gsub('^MeterConnection', '')
                truth(not source:find("'" .. suffix .. "'", 1, true), script .. ' names static ' .. name)
            end
        end
    end)

    -- One valid tick per second from `from` to `to`, each fed to the speed window.
    local function run(model, speed, from, to, overrides)
        local sample = input(overrides)
        for now = from, to do
            Core.speedSample(speed, Core.step(model, sample, now), sample.inbound, sample.outbound, now)
        end
    end
    local function row(speed, units)
        local label, value = Core.speedText(speed, units or 'bits')
        return label .. '; ' .. value
    end

    test('speed row goes from Click to run through Testing to Peak seen with separate in and out peaks', function()
        local model, speed = ready(), Core.newSpeed()
        equal(row(speed), 'Speed test; Click to run')
        equal(Core.speedToggle(speed, model.identity, 102), true)
        equal(row(speed), 'Testing; --')
        run(model, speed, 103, 103, {inbound = 312400000, outbound = 1000})
        run(model, speed, 104, 104, {inbound = 5000, outbound = 41200000})
        equal(row(speed), 'Testing; 312 / 41.2 Mbit/s')
        run(model, speed, 105, 191)
        equal(speed.state, 'testing', '89 s in')
        run(model, speed, 192, 192)
        equal(row(speed), 'Peak seen; 312 / 41.2 Mbit/s', '90 s in')
        run(model, speed, 193, 193, {inbound = 9e9, outbound = 9e9})
        equal(row(speed), 'Peak seen; 312 / 41.2 Mbit/s', 'nothing counts after the window')
    end)
    test('a second toggle stops early keeping the peaks, and the next starts from nothing', function()
        local model, speed = ready(), Core.newSpeed()
        Core.speedToggle(speed, model.identity, 102)
        run(model, speed, 103, 105, {inbound = 80000000, outbound = 8000000})
        equal(Core.speedToggle(speed, model.identity, 105), false)
        run(model, speed, 106, 107, {inbound = 9e9})
        equal(row(speed), 'Peak seen; 80.0 / 8.00 Mbit/s')
        equal(Core.speedToggle(speed, model.identity, 107), true)
        equal(row(speed), 'Testing; --')
    end)
    test('a window that ran out between ticks counts as a result, not as Testing', function()
        local model, speed = ready(), Core.newSpeed()
        Core.speedToggle(speed, model.identity, 102)
        equal(Core.speedToggle(speed, model.identity, 500), true)
        equal(speed.started, 500)
        Core.speedSample(speed, {valid = true, identity = model.identity, step = 1}, 1, 1, 400)
        equal(row(speed), 'Peak seen; --', 'a clock set back ends the window')
    end)
    test('invalid and late samples never reach the peaks', function()
        local model, speed = ready(), Core.newSpeed()
        Core.speedToggle(speed, model.identity, 102)
        run(model, speed, 103, 103, {inbound = 1000000, outbound = 1000000})
        local big = {inbound = 9e9, outbound = 9e9}
        run(model, speed, 105, 105, big)          -- 2 s step: valid for the graph, skipped here
        run(model, speed, 106, 106, {state = -1, inbound = 9e9})   -- dropped link
        run(model, speed, 107, 108, big)          -- warm-up after the drop
        run(model, speed, 120, 122, big)          -- clock gap, then warm-up again
        equal(speed.peakIn, 9e9, 'the third tick after a gap is a real sample')
        local other = Core.newSpeed()
        local fresh = ready()
        Core.speedToggle(other, fresh.identity, 102)
        run(fresh, other, 104, 104, big)
        run(fresh, other, 105, 105, {state = -1})
        run(fresh, other, 106, 107, big)
        run(fresh, other, 111, 112, big)
        equal(row(other), 'Testing; --')
        run(fresh, other, 200, 202, big)
        equal(row(other), 'Peak seen; --', 'no valid sample in the whole window')
    end)
    test('another adapter clears the result during and after a test; a short drop does not', function()
        for _, stop in ipairs({false, true}) do
            local model, speed = ready(), Core.newSpeed()
            Core.speedToggle(speed, model.identity, 102)
            run(model, speed, 103, 104)
            if stop then Core.speedToggle(speed, model.identity, 104) end
            run(model, speed, 105, 106, {guid = '0'})
            run(model, speed, 107, 109)
            truth(speed.state ~= 'idle' and speed.peakIn, 'a short drop cleared the result')
            run(model, speed, 110, 110, {guid = secondGuid})
            equal(row(speed), 'Speed test; Click to run')
            equal(speed.peakIn, nil)
        end
        local model, speed = ready(), Core.newSpeed()
        Core.speedToggle(speed, nil, 102)
        run(model, speed, 103, 104)
        equal(speed.state, 'testing', 'the first known adapter is adopted, not treated as a change')
    end)
    test('peaks share one unit from the larger value, three figures, rounded half up', function()
        equal(Core.peaks(312400000, 41200000, 'bits'), '312 / 41.2 Mbit/s')
        equal(Core.peaks(1200000000, 950000000, 'bits'), '1.20 / 0.95 Gbit/s')
        equal(Core.peaks(950000000, 1200000000, 'bits'), '0.95 / 1.20 Gbit/s')
        equal(Core.peaks(312400000, 41200000, 'bytes'), '39.1 / 5.15 MB/s')
        equal(Core.peaks(9996000, 99960000, 'bits'), '10.0 / 100 Mbit/s')
        equal(Core.peaks(999600000, 5000000, 'bits'), '1.00 / 0.01 Gbit/s')
        equal(Core.peaks(0, 0, 'bits'), '0.00 / 0.00 bit/s')
        equal(Core.peaks(1, 1, 'invalid'), 'Check units')
        equal(Core.peaks(0/0, 1, 'bits'), '--')
    end)
    -- Synthetic CLI output: documentation-range addresses, invented speeds.
    local CLI_RESULT = '{"type":"result","ping":{"jitter":0.7,"latency":12.4},'
        .. '"download":{"bandwidth":39050000,"bytes":1,"latency":{"iqm":38.9}},'
        .. '"upload":{"bandwidth":5150000,"bytes":1,"latency":{"iqm":4.3}},'
        .. '"interface":{"externalIp":"203.0.113.9"}}'

    test('CLI output parses bytes per second into bits per second and ping', function()
        local parsed = assert(Core.parseSpeed(CLI_RESULT))
        equal(parsed.inbound, 312400000)
        equal(parsed.outbound, 41200000)
        equal(parsed.ping, 12.4)
        equal(Core.parseSpeed('[info] noise\r\n' .. CLI_RESULT .. '\r\n').inbound, 312400000, 'leading log line')
        for _, bad in ipairs({'', 'not json', '{"type":"log","message":"x"}',
            '{"type":"result","download":{"bandwidth":1}}'}) do
            equal(Core.parseSpeed(bad), nil, bad)
        end
    end)

    -- A controller that also accepts the row's process and redraw bangs.
    local function clicker()
        local mock = controller()
        local env = mock.environment
        local base = env.SKIN.Bang
        mock.opened, mock.commands, mock.warnings, mock.activated = {}, {}, 0, {}
        function env.SKIN:Bang(bang, ...)
            if bang == '!ActivateConfig' then
                local config, file = ...
                mock.activated[#mock.activated + 1] = config .. ' ' .. file; return
            end
            if bang == '!Log' then mock.warnings = mock.warnings + 1; return end
            if bang:sub(1, 1) == '[' then mock.opened[#mock.opened + 1] = bang; return end
            if bang == '!CommandMeasure' then
                local command, measure = ...
                equal(measure == 'MeasureNetworkSpeedRun' or command == 'MeasureNetworkSpeedRun', true, 'command target')
                mock.commands[#mock.commands + 1] = measure == 'MeasureNetworkSpeedRun' and command or measure
                return
            end
            -- As in Rainmeter: with UpdateDivider=-1 a script reads the value of the last update.
            if bang == '!UpdateMeasure' and ... == 'MeasureNetworkSpeedRun' then mock.read = mock.code end
            if bang == '!UpdateMeter' or bang == '!UpdateMeasure' or bang == '!Redraw' then return end
            return base(self, bang, ...)
        end
        function mock:shown()
            return self.latest['MeterNetworkSpeedLabel:Text'] .. '; ' .. self.latest['MeterNetworkSpeedValue:Text']
        end
        function mock:finish(output, code) self.output, self.code = output, code or 1; env.SpeedFinished() end
        for _ = 1, 3 do mock:tick() end
        return mock
    end

    test('a click runs the CLI hidden, never with a terms flag, and shows its result', function()
        local mock = clicker()
        local env = mock.environment
        equal(mock:shown(), 'Speed test; Click to run')
        env.SpeedClick()
        equal(mock.commands[1], 'Run')
        -- Launched directly: Kill and Timeout reach only the process RunCommand started.
        equal(mock.latest['MeasureNetworkSpeedRun:Program'], 'speedtest.exe')
        local parameter = mock.latest['MeasureNetworkSpeedRun:Parameter']
        equal(parameter, '--format=json --progress=no')
        truth(not parameter:find('accept', 1, true), 'the skin accepted terms for the user')
        equal(mock:shown(), 'Testing; Ookla CLI')
        mock:tick()
        equal(mock:shown(), 'Testing; Ookla CLI', 'a controller tick ended the run')
        mock:finish(CLI_RESULT)
        equal(mock:shown(), '12 ms; 312 / 41.2 Mbit/s')
        mock.variables.NetworkUnits = 'bytes'; mock:tick()
        equal(mock:shown(), '12 ms; 39.1 / 5.15 MB/s')
        equal(#mock.opened, 0, 'a browser opened beside the CLI')
    end)
    test('a second click while the CLI runs stops it and ignores its late output', function()
        local mock = clicker()
        mock.environment.SpeedClick()
        mock.environment.SpeedClick()
        equal(mock.commands[2], 'Kill')
        equal(mock:shown(), 'Speed test; Click to run')
        mock:finish(CLI_RESULT)
        equal(mock:shown(), 'Speed test; Click to run')
        equal(#mock.opened, 0)
    end)
    test('the speed icon shows play, or stop while a test runs, and fills on hover', function()
        local mock = clicker()
        local function shape(option) return mock.latest['MeterNetworkSpeedIcon:' .. option] or '' end
        contains(shape('Shape2'), 'Path Play')
        local rest = shape('Shape')
        mock.environment.SpeedHover(1)
        truth(shape('Shape') ~= rest, 'hover did not change the icon')
        mock.environment.SpeedHover(0)
        equal(shape('Shape'), rest)
        mock.environment.SpeedClick()
        contains(shape('Shape2'), 'Path Stop')
        mock:finish(CLI_RESULT)
        contains(shape('Shape2'), 'Path Play')
    end)
    test('without the CLI the row says so and opens nothing by itself', function()
        local mock = clicker()
        mock.environment.SpeedClick()
        mock:finish('', 103)
        equal(#mock.opened, 0, 'a browser opened without an explanation')
        equal(mock:shown(), 'CLI missing; Open setup')
        mock:tick()
        equal(mock:shown(), 'CLI missing; Open setup')
    end)
    test('the next click opens Network settings, not the browser or the CLI', function()
        local mock = clicker()
        mock.environment.SpeedClick(); mock:finish('', 103)
        mock.environment.SpeedClick()
        equal(mock.activated[1], 'Parallax\\Network\\Settings Settings.ini')
        equal(#mock.opened, 0); equal(#mock.commands, 1)
        equal(mock:shown(), 'CLI missing; Open setup')
    end)
    test('the web test from settings opens the site and records peaks', function()
        local mock = clicker()
        mock.environment.SpeedClick(); mock:finish('', 103)
        mock.environment.SpeedWeb()
        equal(#mock.opened, 1)
        equal(mock.opened[1], '["https://www.speedtest.net/"]')
        equal(mock:shown(), 'Testing; --')
        mock.environment.SpeedWeb()
        equal(#mock.opened, 2, 'asking again did not reopen the site')
        equal(mock:shown(), 'Testing; --', 'asking again ended the recording')
    end)
    test('a failed or silent CLI run says so, and the next click opens the browser', function()
        -- The last is the usage text an unknown option prints; it names the terms flags.
        for _, output in ipairs({'', '[error] Cannot resolve host',
            'Unrecognized option --x\r\n  --accept-license\r\n  --accept-gdpr'}) do
            local mock = clicker()
            mock.environment.SpeedClick()
            mock:finish(output)
            equal(mock:shown(), 'Test failed; Click for web')
            equal(#mock.opened, 0, 'the browser opened without a click')
            mock.environment.SpeedClick()
            equal(#mock.opened, 1)
        end
    end)
    test('unaccepted terms are left to the user in a visible console', function()
        local mock = clicker()
        mock.environment.SpeedClick()
        mock:finish('License acceptance required. Accept this license to continue.')
        equal(mock:shown(), 'Speed test; Accept terms')
        mock.environment.SpeedClick()
        equal(mock.opened[1], '["cmd.exe" "/k" "speedtest"]')
        equal(mock:shown(), 'Speed test; Click to run')
    end)
    local HISTORY = 'C:\\Settings\\Parallax-speedtests.csv'
    local LOGGED = '{"type":"result","ping":{"latency":12.4},"download":{"bandwidth":39050000},'
        .. '"upload":{"bandwidth":5150000},"interface":{"externalIp":"203.0.113.9"},'
        .. '"server":{"id":1,"name":"Example, \\"Net\\"","location":"=Springfield","ip":"198.51.100.7"},'
        .. '"result":{"id":"x","url":"https://www.speedtest.net/result/c/abc"}}'
    local HEADER = '\239\187\191date,download_mbps,upload_mbps,ping_ms,server,location,result_url\r\n'
    local LINE = '2030-01-02 03:04:05,312.40,41.20,12,"Example, ""Net""","\'=Springfield","https://www.speedtest.net/result/c/abc"\r\n'

    local function logged(setting)
        local mock = clicker()
        mock.variables.SETTINGSPATH = 'C:\\Settings\\'
        mock.variables.NetworkSpeedLog = setting
        return mock
    end
    local function runOnce(mock, output, code)
        mock.environment.SpeedClick()
        mock:finish(output, code)
    end

    test('with the log on, each CLI result appends one safe CSV line under one header', function()
        local mock = logged('1')
        runOnce(mock, LOGGED)
        equal(mock.files[HISTORY], HEADER .. LINE)
        runOnce(mock, LOGGED)
        equal(mock.files[HISTORY], HEADER .. LINE .. LINE)
        truth(not mock.files[HISTORY]:find('203.0.113.9', 1, true), 'an address was logged')
        truth(not mock.files[HISTORY]:find('198.51.100.7', 1, true), 'the server address was logged')
    end)
    test('server text cannot start a formula, whichever delimiter a spreadsheet uses', function()
        -- input -> the quoted cell
        local cases = {
            {'x;=1+1', '"x =1+1"'}, {' =1+1', '"\'=1+1"'}, {';=1+1', '"\'=1+1"'},
            {'x\t=1+1', '"x =1+1"'}, {'\r\n@SUM(A1)', '"\'@SUM(A1)"'}, {'+1', '"\'+1"'},
            {'-1', '"\'-1"'}, {'a";=1', '"a"" =1"'}, {'Plain', '"Plain"'}, {'', '""'},
        }
        for _, case in ipairs(cases) do
            local line = Core.historyLine({inbound = 1e6, outbound = 1e6, ping = 1, server = case[1]}, 'D')
            equal(line, 'D,1.00,1.00,1,' .. case[2] .. ',"",""\r\n', case[1])
        end
    end)
    test('with the log off or unset, nothing is opened or written', function()
        for _, setting in ipairs({'0', 'yes', false}) do
            local mock = logged(setting or nil)
            runOnce(mock, LOGGED)
            equal(mock.opens, 0)
        end
    end)
    test('failed, missing and stopped runs log nothing', function()
        local mock = logged('1')
        runOnce(mock, '[error] no route')
        mock = logged('1'); runOnce(mock, '', 103)
        mock = logged('1'); mock.environment.SpeedClick(); mock.environment.SpeedClick(); mock:finish(LOGGED)
        equal(mock.opens, 0)
    end)
    test('a history file that cannot be opened still shows the result and warns', function()
        local mock = logged('1')
        mock.failOpen = true
        runOnce(mock, LOGGED)
        contains(mock:shown(), '312 / 41.2')
        equal(mock.warnings, 1)
    end)

    test('another adapter clears a CLI result', function()
        local mock = clicker()
        mock.environment.SpeedClick()
        mock:finish(CLI_RESULT)
        mock.sample.guid = secondGuid; mock:tick()
        equal(mock:shown(), 'Speed test; Click to run')
    end)

    test('the row shows Click to run, Testing and Peak seen with the peaks at once on each toggle', function()
        local mock = controller()
        local env = mock.environment
        local base = env.SKIN.Bang
        function env.SKIN:Bang(bang, ...)
            if bang == '!UpdateMeter' or bang == '!Redraw' then return end
            return base(self, bang, ...)
        end
        local function shown()
            return mock.latest['MeterNetworkSpeedLabel:Text'] .. '; ' .. mock.latest['MeterNetworkSpeedValue:Text']
        end
        for _ = 1, 3 do mock:tick() end
        equal(shown(), 'Speed test; Click to run')
        env.SpeedRecord()
        equal(shown(), 'Testing; --')
        mock.sample.inbound, mock.sample.outbound = 312400000, 41200000
        mock:tick()                             -- the toggle's own second does not count
        equal(shown(), 'Testing; --')
        mock:tick()
        equal(shown(), 'Testing; 312 / 41.2 Mbit/s')
        mock.variables.NetworkUnits = 'bytes'; mock:tick()
        equal(shown(), 'Testing; 39.1 / 5.15 MB/s')
        mock.variables.NetworkUnits = 'bits'
        for _ = 1, 90 do mock:tick() end
        equal(shown(), 'Peak seen; 312 / 41.2 Mbit/s')
    end)

    test('the speed row sits under the live speeds, is clickable and pushes the rule and graph down', function()
        -- Only the three click lines may start a test, and no skin file may open a page itself.
        local calls = 0
        for _, file in ipairs({'Meters.inc', 'Measures.inc', 'ConnectionMeters.inc', 'ConnectionMeasures.inc',
            '..\\..\\..\\Network\\Network.ini'}) do
            local data = read(fixtures.moduleRoot .. '\\' .. file)
            local _, found = data:gsub('SpeedClick', '')
            calls = calls + found
            assert(not data:lower():find('http', 1, true), file .. ' holds a web address')
            assert(not data:lower():find('speedtest', 1, true), file .. ' names the test site')
        end
        assert(calls == 4, 'SpeedClick occurs ' .. calls .. ' times, expected 4')
        local meters = sectionBodies(fixtures.moduleRoot .. '\\Meters.inc')
        for _, name in ipairs({'MeterNetworkSpeedHit', 'MeterNetworkSpeedLabel', 'MeterNetworkSpeedValue'}) do
            contains(meters[name], 'Y=(#NetworkLower#+48*#Scale#+#DataBarThicknessPx#)')
            contains(meters[name], 'LeftMouseUpAction=[!CommandMeasure MeasureNetworkController "SpeedClick()"]')
        end
        contains(meters.MeterNetworkTrafficRule, 'Y=(#NetworkLower#+70*#Scale#+#DataBarThicknessPx#)')
        for _, name in ipairs({'MeterNetworkGrid', 'MeterNetworkInGraph', 'MeterNetworkOutGraph'}) do
            contains(meters[name], 'Y=(#NetworkLower#+76*#Scale#+#DataBarThicknessPx#)')
        end
        contains(read(fixtures.moduleRoot .. '\\..\\..\\..\\Network\\Network.ini'), 'Round((402-#NetworkTwo#*122)*#Scale#)')
        contains(read(fixtures.moduleRoot .. '\\..\\..\\Geometry.inc'), 'PlaceNetworkHeight=(Round(402*#Scale#)')
    end)

    test('recording changes nothing about the live rates, the 60-sample history or the graph', function()
        local plain, recording = controller(), controller()
        for _, mock in ipairs({plain, recording}) do
            local base = mock.environment.SKIN.Bang
            mock.environment.SKIN.Bang = function(self, bang, ...)
                if bang == '!UpdateMeter' or bang == '!Redraw' then return end
                return base(self, bang, ...)
            end
        end
        local function same(tick)
            for _, pair in ipairs({{plain, recording}, {recording, plain}}) do
                for key, value in pairs(pair[1].latest) do
                    if not key:match('^MeterNetworkSpeed') then equal(pair[2].latest[key], value, key .. ' at tick ' .. tick) end
                end
            end
        end
        local states = {}
        for tick = 1, 200 do
            for _, mock in ipairs({plain, recording}) do
                mock.sample.inbound, mock.sample.outbound = tick * 100000, (201 - tick) * 1000
            end
            -- A test stopped early, then one left to run out.
            if tick == 20 or tick == 30 or tick == 80 then recording.environment.SpeedRecord() end
            plain:tick(); recording:tick()
            same(tick)
            states[recording.latest['MeterNetworkSpeedLabel:Text']] = true
        end
        truth(states['Speed test'] and states.Testing and states['Peak seen'], 'all three row states were compared')
        equal(recording.latest['MeterNetworkSpeedLabel:Text'], 'Peak seen')
        local points = 0
        for _ in recording.latest['MeterNetworkInGraph:History']:gmatch('[%d.]+,[%d.]+') do points = points + 1 end
        equal(points, 60, 'history length')
    end)

    report[#report + 1] = string.format('SUMMARY: %d passed, %d failed', passed, failed)
    return table.concat(report, '\n') .. '\n'
end

return Suite
