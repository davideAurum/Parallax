-- Original Parallax pure presentation/state logic. Input rates are native bits/s.
local M = { HISTORY = 60 }

function M.finite(n)
    return type(n) == 'number' and n == n and n ~= math.huge and n ~= -math.huge
end

function M.safe(s)
    -- Adapter labels are data, never executable Rainmeter variable/action text.
    return tostring(s or ''):gsub('[%c#%[%]]', ' ')
end

local function trim(s)
    return tostring(s or ''):match('^%s*(.-)%s*$')
end

-- Speed test row. A result from Ookla's command-line tool, or, when the test runs
-- in the browser instead, peaks of the meter's own one-second samples over a
-- window of wall-clock seconds. Both are held in memory only. Nothing here opens,
-- launches or contacts anything.
M.SPEED_SECONDS = 90

function M.newSpeed()
    return { state = 'idle' }
end

local function expireSpeed(speed, now)
    if speed.state == 'testing' and (now - speed.started >= M.SPEED_SECONDS or now < speed.started) then
        speed.state = 'done'
    end
end

-- Stops a running window, keeping its peaks; otherwise starts a new one.
-- True when a window started.
function M.speedToggle(speed, identity, now)
    expireSpeed(speed, now)
    if speed.state == 'testing' then
        speed.state = 'done'
        return false
    end
    speed.state, speed.started, speed.identity = 'testing', now, identity
    speed.peakIn, speed.peakOut = nil, nil
    return true
end

-- One controller tick: `result` is M.step's answer for these rates.
function M.speedSample(speed, result, inbound, outbound, now)
    -- Only a browser window and a held result belong to an adapter.
    if speed.state ~= 'testing' and speed.state ~= 'done' and speed.state ~= 'result' then return end
    if result.identity then
        -- Another adapter's peaks would be misleading; a short drop has no identity.
        if speed.identity and result.identity ~= speed.identity then
            speed.state, speed.identity, speed.peakIn, speed.peakOut = 'idle', nil, nil, nil
            return
        end
        speed.identity = result.identity
    end
    if speed.state ~= 'testing' then return end
    local since = now - speed.started
    -- A late tick (a clock step over 1 s) cannot inflate a peak.
    if result.valid and result.step and result.step <= 1 and since > 0 and since <= M.SPEED_SECONDS then
        speed.peakIn = math.max(speed.peakIn or 0, inbound)
        speed.peakOut = math.max(speed.peakOut or 0, outbound)
    end
    expireSpeed(speed, now)
end

local function halfUp(n, decimals)
    local factor = 10 ^ decimals
    -- The slack keeps a binary 39.049999... that means 39.05 rounding up.
    return math.floor(n * factor + 0.5 + 1e-7) / factor
end

-- Two decimals under 10, one under 100, none from 100, decided after rounding.
local function figures(n)
    local r = halfUp(n, 2)
    if r < 10 then return string.format('%.2f', r), r end
    r = halfUp(n, 1)
    if r < 100 then return string.format('%.1f', r), r end
    r = halfUp(n, 0)
    return string.format('%.0f', r), r
end

-- Both directions in one unit, chosen from the larger.
function M.peaks(inbound, outbound, units)
    if not M.finite(inbound) or not M.finite(outbound) or inbound < 0 or outbound < 0 then return '--' end
    local factor, labels = 1, {'bit/s', 'kbit/s', 'Mbit/s', 'Gbit/s', 'Tbit/s'}
    if units == 'bytes' then
        factor, labels = 8, {'B/s', 'KB/s', 'MB/s', 'GB/s', 'TB/s'}
    elseif units ~= 'bits' then
        return 'Check units'
    end
    local a, b = inbound / factor, outbound / factor
    local i, base = 1, 1
    while i < #labels and select(2, figures(math.max(a, b) / base)) >= 1000 do i, base = i + 1, base * 1000 end
    return string.format('%s / %s %s', (figures(a / base)), (figures(b / base)), labels[i])
end

-- The CLI's --format=json result line: bandwidth is in bytes per second. Speeds,
-- ping, the server's name and place and the result's link are read; the addresses
-- and provider in it are left alone.
function M.parseSpeed(output)
    output = tostring(output or '')
    if not output:find('"type":"result"', 1, true) then return nil end
    local function field(object, name)
        local body = output:match('"' .. object .. '":(%b{})')
        return body and tonumber(body:match('"' .. name .. '":([%d.]+)'))
    end
    local down, up = field('download', 'bandwidth'), field('upload', 'bandwidth')
    if not down or not up then return nil end
    local function text(object, name)
        local body = output:match('"' .. object .. '":(%b{})')
        -- Escaped quotes and slashes are unescaped after finding the closing quote.
        local raw = body and body:gsub('\\"', '\1'):match('"' .. name .. '":"([^"]*)"')
        return raw and (raw:gsub('\1', '"'):gsub('\\/', '/')) or nil
    end
    local url = text('result', 'url')
    if url and url:sub(1, 26) ~= 'https://www.speedtest.net/' then url = nil end
    return { inbound = down * 8, outbound = up * 8, ping = field('ping', 'latency'),
        server = text('server', 'name'), location = text('server', 'location'), url = url }
end

-- The opt-in history of CLI results: one CSV file beside Rainmeter's settings, so
-- replacing the skin keeps it.
M.HISTORY_NAME = 'Parallax-speedtests.csv'
M.HISTORY_HEADER = '\239\187\191date,download_mbps,upload_mbps,ping_ms,server,location,result_url\r\n'

function M.historyPath(settings)
    settings = tostring(settings or '')
    if settings == '' or settings:find('[%c"]') then return nil end
    return settings .. M.HISTORY_NAME
end

-- Server text comes from a stranger: no line breaks, and nothing a spreadsheet
-- would run as a formula. Some locales split CSV at semicolons, where quotes in
-- mid-line protect nothing, so those go too.
local function cell(value)
    local s = trim(tostring(value or ''):gsub('[%c;]', ' '))
    if s:find('^[=+%-@]') then s = "'" .. s end
    return '"' .. s:gsub('"', '""') .. '"'
end

function M.historyLine(result, date)
    return table.concat({ date, string.format('%.2f', result.inbound / 1e6),
        string.format('%.2f', result.outbound / 1e6),
        result.ping and string.format('%.0f', result.ping) or '',
        cell(result.server), cell(result.location), cell(result.url) }, ',') .. '\r\n'
end

-- The CLI stopped to ask for its terms. A usage message also names the
-- --accept flags, so those lines do not count.
function M.needsTerms(output)
    local text = tostring(output or ''):lower()
    if text:find('unrecognized option', 1, true) then return false end
    return text:find('license', 1, true) ~= nil or text:find('gdpr', 1, true) ~= nil
end

-- The row's label and value.
function M.speedText(speed, units)
    if speed.state == 'idle' then return 'Speed test', 'Click to run' end
    if speed.state == 'running' then return 'Testing', 'Ookla CLI' end
    if speed.state == 'missing' then return 'CLI missing', 'Open setup' end
    if speed.state == 'failed' then return 'Test failed', 'Click for web' end
    if speed.state == 'terms' then return 'Speed test', 'Accept terms' end
    if speed.state == 'result' then
        local label = speed.ping and string.format('%.0f ms', speed.ping) or 'Result'
        return label, M.peaks(speed.peakIn, speed.peakOut, units)
    end
    local value = speed.peakIn and M.peaks(speed.peakIn, speed.peakOut, units) or '--'
    return speed.state == 'testing' and 'Testing' or 'Peak seen', value
end

function M.ceiling(s)
    local n = tonumber(s)
    if M.finite(n) and n > 0 and M.finite(n * 1000000) then return n * 1000000 end
end

-- Automatic graph scale in bits/s: the largest sample in the window (either
-- direction) plus 10% headroom, rounded up to a 1-2-5 step of the display
-- units so the axis reads cleanly (bytes mode steps in B/s, not in bit/s).
-- The floor keeps an idle link from magnifying noise: 1 Mbit/s, or 100 KB/s.
function M.autoCeiling(history, units)
    local factor = units == 'bytes' and 8 or 1
    local peak = 0
    for _, sample in ipairs(history) do
        for _, n in ipairs(sample) do
            if M.finite(n) and n > peak then peak = n end
        end
    end
    local target = math.max(peak / factor * 1.1, units == 'bytes' and 1e5 or 1e6)
    local decade = 10 ^ math.floor(math.log10(target))
    for _, step in ipairs({1, 2, 5, 10}) do
        if step * decade >= target * (1 - 1e-9) then return step * decade * factor end
    end
end

function M.rate(bits, units)
    if not M.finite(bits) or bits < 0 then return '--' end
    local n, base, labels = bits, 1000, {'bit/s', 'kbit/s', 'Mbit/s', 'Gbit/s', 'Tbit/s'}
    if units == 'bytes' then
        n, base, labels = bits / 8, 1000, {'B/s', 'KB/s', 'MB/s', 'GB/s', 'TB/s'}
    elseif units ~= 'bits' then
        return 'Check units'
    end
    local i = 1
    while n >= base and i < #labels do n, i = n / base, i + 1 end
    return string.format('%.1f %s', n, labels[i])
end

local function validGuid(guid)
    local g = trim(guid)
    if g:sub(1, 1) == '{' and g:sub(-1) == '}' then g = g:sub(2, -2) end
    if not g:match('^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$') then return false end
    return g:gsub('[0%-]', '') ~= ''
end

function M.identity(input)
    local selector = trim(input.selector)
    local n = tonumber(selector)
    if selector == '' or (n and (not selector:match('^%d+$')
        or n <= 0 or n ~= math.floor(n) or n > 2147483647)) then
        return nil, 'Select one adapter; index 0 unsupported'
    end
    if not validGuid(input.guid) then return nil, 'Adapter unavailable' end
    -- Invalid names can silently select Best or ALL, depending on native measure/version.
    if selector:lower() ~= 'best' and not n
        and selector:lower() ~= trim(input.alias):lower()
        and selector:lower() ~= trim(input.description):lower() then
        return nil, 'Configured adapter not found'
    end
    return selector .. '|' .. input.guid:lower()
end

function M.new()
    return { identity = nil, ready = false, warmup = 2, history = {}, lastTime = nil }
end

function M.step(model, input, now)
    local identity, errorText = M.identity(input)
    local step = model.lastTime and now - model.lastTime
    local gap = step and (step > 3 or step <= 0)
    model.lastTime = now
    if identity ~= model.identity or gap then
        model.identity, model.ready, model.warmup, model.history = identity, false, 2, {}
    end
    local state, valid = errorText, false
    if identity then
        if input.state == -1 then
            state = 'Adapter disconnected'
        elseif input.status ~= 1 then
            local states = { [-3] = 'Adapter not present', [-2] = 'Lower layer down',
                [-1] = 'Adapter down', [0] = 'Adapter status unknown',
                [2] = 'Adapter dormant', [3] = 'Adapter testing' }
            state = states[input.status] or 'Adapter unavailable'
        elseif not model.ready or model.warmup > 0 then
            -- A selector change does not reset native Net counter baselines.
            -- Discard two ticks after startup/change/reconnect or a detected clock gap.
            model.ready = true
            model.warmup = math.max(0, model.warmup - 1)
            state = 'Adapter up / sampling...'
        elseif not M.finite(input.inbound) or not M.finite(input.outbound)
            or input.inbound < 0 or input.outbound < 0 then
            state = 'Sample unavailable'
        else
            valid, state = true, 'Adapter up / 1 s samples'
        end
    end
    if not identity or input.state == -1 or input.status ~= 1 then
        model.ready, model.warmup = false, 2
    end
    if valid then
        table.insert(model.history, { input.inbound, input.outbound })
        if #model.history > M.HISTORY then table.remove(model.history, 1) end
    else
        -- Clearing is explicit: unknown samples are never represented as measured zeros.
        model.history = {}
    end
    return { valid = valid, state = state, identity = identity, step = step }
end

function M.path(history, direction, ceiling, width, height, scale)
    if not ceiling or #history == 0 then return '1,1 | LineTo 1,1', false end
    local inset = 2 * scale
    local w, h = math.max(0, width - 2 * inset), math.max(0, height - 2 * inset)
    local path, clipped = {}, false
    for i, sample in ipairs(history) do
        local n = sample[direction]
        clipped = clipped or n > ceiling
        local x = inset + w * (M.HISTORY - #history + i - 1) / (M.HISTORY - 1)
        local y = inset + h * (1 - math.min(1, math.max(0, n / ceiling)))
        table.insert(path, string.format(i == 1 and '%.3f,%.3f' or 'LineTo %.3f,%.3f', x, y))
    end
    -- A single sample has no invented predecessor; a zero-length path draws no line.
    if #history == 1 then table.insert(path, 'LineTo ' .. path[1]) end
    return table.concat(path, ' | '), clipped
end

return M
