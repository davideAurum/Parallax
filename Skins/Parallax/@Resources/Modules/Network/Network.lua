-- Native Rainmeter owns telemetry. This script formats values and bounded history.
-- No polling processes or remote requests. The only file written is the opt-in
-- speed test history. The one outward
-- actions: a click runs Ookla's Speedtest CLI once, hidden, when one is on PATH; a
-- missing CLI is said in the row; a fixed address goes to the default browser after a
-- failed run or when asked from Network settings.
local Core, model, options, speed
local SPEED_SITE = 'https://www.speedtest.net/'
local SPEED_RUN = 'MeasureNetworkSpeedRun'
-- No --accept-license or --accept-gdpr: accepting Ookla's terms is the user's act.
-- Started directly, never through cmd.exe: RunCommand's Kill and Timeout end
-- only the process it launched.
local SPEED_PROGRAM = 'speedtest.exe'
local SPEED_ARGUMENTS = '--format=json --progress=no'
local NOT_LAUNCHED = 103   -- RunCommand's value when Windows cannot start it
local function setting(key, default)
    return SKIN:GetVariable(key, default)
end

local function value(name, isString)
    local measure = SKIN:GetMeasure('MeasureNetwork' .. name)
    if not measure then return isString and '' or nil end
    if isString then return measure:GetStringValue() end
    return measure:GetValue()
end

local function option(meter, key, text)
    text = tostring(text)
    local id = meter .. ':' .. key
    if options[id] ~= text then
        SKIN:Bang('!SetOption', 'MeterNetwork' .. meter, key, text)
        options[id] = text
    end
end

local function text(meter, content)
    option(meter, 'Text', Core.safe(content))
end

function Initialize()
    Core = dofile(SELF:GetOption('CoreFile'))
    model, options, speed = Core.new(), {}, Core.newSpeed()
end

-- The row's icon: play, or stop while a click would end a test; filled when hovered.
local hover = false
local function renderIcon()
    local scale = tonumber(setting('Scale', '1')) or 1
    local accent = setting('AccentColor', '203,97,41')
    local glyph = (speed.state == 'running' or speed.state == 'testing') and 'Stop' or 'Play'
    SKIN:Bang('!SetOption', 'MeterNetworkSpeedIcon', 'Shape', string.format(
        'Ellipse %.2f,%.2f,%.2f | Fill Color %s | StrokeWidth %.2f | Stroke Color %s',
        8 * scale, 9 * scale, 7 * scale, hover and accent or '0,0,0,1', scale, accent))
    SKIN:Bang('!SetOption', 'MeterNetworkSpeedIcon', 'Shape2', string.format(
        'Path %s | Fill Color %s | StrokeWidth 0', glyph,
        hover and setting('GraphBackgroundColor', '0,0,0') or accent))
end

function SpeedHover(over)
    hover = over == true or over == 1
    renderIcon()
    SKIN:Bang('!UpdateMeter', 'MeterNetworkSpeedIcon')
    SKIN:Bang('!Redraw')
end

local function renderSpeed()
    renderIcon()
    local label, content = Core.speedText(speed, setting('NetworkUnits', 'bits'):lower())
    text('SpeedLabel', label)
    text('SpeedValue', content)
end

function Update()
    local input = {
        selector = setting('NetworkInterface', 'Best'),
        alias = value('Alias', true), description = value('Description', true),
        guid = value('Guid', true), status = value('Status'), state = value('State'),
        inbound = value('In'), outbound = value('Out')
    }
    local now = os.time()
    local result = Core.step(model, input, now)
    Core.speedSample(speed, result, input.inbound, input.outbound, now)
    renderSpeed()
    local units = setting('NetworkUnits', 'bits'):lower()
    local width = SELF:GetNumberOption('GraphWidth', 248)
    local height = SELF:GetNumberOption('GraphHeight', 48)
    local scale = SELF:GetNumberOption('GraphScale', 1)
    -- Both traces share one axis that follows the largest sample in the window.
    local ceiling = Core.autoCeiling(model.history, units)
    for index, direction in ipairs({'In', 'Out'}) do
        local rate = index == 1 and input.inbound or input.outbound
        local path = Core.path(model.history, index, ceiling, width, height, scale)
        text(direction .. 'Rate', result.valid and Core.rate(rate, units) or '--')
        option(direction .. 'Graph', 'History', path)
        option(direction .. 'Graph', 'Shape2', #model.history > 1 and ceiling
            and ('Path History | Stroke Color ' .. setting(index == 1 and 'NetworkInColor' or 'NetworkOutColor', '220,220,220')
                .. ' | StrokeWidth ' .. tostring(scale) .. ' | Fill Color 0,0,0,0')
            or 'Line 1,1,1,1 | StrokeWidth 0')
    end
    return result.valid and 1 or 0
end


-- Draws the row at once instead of waiting for the next tick.
local function showSpeed()
    renderSpeed()
    for _, name in ipairs({'SpeedIcon', 'SpeedLabel', 'SpeedValue'}) do SKIN:Bang('!UpdateMeter', 'MeterNetwork' .. name) end
    SKIN:Bang('!Redraw')
end

-- Starts or stops the recording window without opening anything; true when one
-- started. Tests and QA call this.
function SpeedRecord()
    local started = Core.speedToggle(speed, model.identity, os.time())
    showSpeed()
    return started
end

-- Open the site once per test, never while one is recording.
local function browse()
    if SpeedRecord() then SKIN:Bang('["' .. SPEED_SITE .. '"]') end
end

-- The row's click.
-- Network settings' "Test on web": open the site, and record peaks unless already doing so.
function SpeedWeb()
    if speed.state == 'running' then return end
    if speed.state == 'testing' then SKIN:Bang('["' .. SPEED_SITE .. '"]'); return end
    browse()
end

function SpeedClick()
    if speed.state == 'missing' then
        return SKIN:Bang('!ActivateConfig', 'Parallax\\Network\\Settings', 'Settings.ini')
    end
    if speed.state == 'testing' or speed.state == 'failed' then return browse() end
    if speed.state == 'running' then
        speed = Core.newSpeed()
        SKIN:Bang('!CommandMeasure', SPEED_RUN, 'Kill')
    elseif speed.state == 'terms' then
        -- A visible console, so the user reads the terms and answers them.
        speed = Core.newSpeed()
        SKIN:Bang('["cmd.exe" "/k" "speedtest"]')
    else
        speed = { state = 'running' }
        SKIN:Bang('!SetOption', SPEED_RUN, 'Program', SPEED_PROGRAM)
        SKIN:Bang('!SetOption', SPEED_RUN, 'Parameter', SPEED_ARGUMENTS)
        SKIN:Bang('!UpdateMeasure', SPEED_RUN)
        SKIN:Bang('!CommandMeasure', SPEED_RUN, 'Run')
    end
    showSpeed()
end

-- Only when Network settings has the log On. A failed write leaves the row alone.
local function record(result)
    if setting('NetworkSpeedLog', '0') ~= '1' then return end
    local path = Core.historyPath(setting('SETTINGSPATH', ''))
    local file = path and io.open(path, 'ab')
    if not file then
        SKIN:Bang('!Log', 'Parallax Network: the speed test history could not be written. Close it if another program has it open.', 'Warning')
        return
    end
    if file:seek('end') == 0 then file:write(Core.HISTORY_HEADER) end
    file:write(Core.historyLine(result, os.date('%Y-%m-%d %H:%M:%S')))
    file:close()
end

-- RunCommand's finish (also on its timeout): read what the CLI printed.
function SpeedFinished()
    if speed.state ~= 'running' then return end
    local run = SKIN:GetMeasure(SPEED_RUN)
    local output = run:GetStringValue()
    SKIN:Bang('!UpdateMeasure', SPEED_RUN) -- UpdateDivider=-1: the value is stale until then
    local result = Core.parseSpeed(output)
    if result then
        speed = { state = 'result', identity = model.identity, ping = result.ping,
            peakIn = result.inbound, peakOut = result.outbound }
        record(result)
    elseif run:GetValue() == NOT_LAUNCHED then
        speed = { state = 'missing' }
    elseif Core.needsTerms(output) then
        speed = { state = 'terms' }
    else
        speed = { state = 'failed' }
    end
    showSpeed()
end
