-- Original, side-effect-free display model for cached UsageMonitor RAM rankings.
-- Alias=RAM, Rollup=1 supplies private working-set bytes grouped by process name.
local M = {}
local MAX_ROWS, MAX_NAME_BYTES, MAX_INTEGER = 5, 1024, 9007199254740991
local forbidden = {['#']=true, ['[']=true, [']']=true, ['%']=true,
    ['"']=true, ["'"]=true, ['!']=true, ['\\']=true}

-- Rainmeter uses Lua 5.1. Validate UTF-8 and remove option/measure expansion syntax
-- before sending external process names to literal Text options.
local function literalName(raw)
    if type(raw) ~= 'string' or #raw == 0 or #raw > MAX_NAME_BYTES then return nil end
    local out, i = {}, 1
    while i <= #raw do
        local first = raw:byte(i)
        local count, point, minimum
        if first < 128 then count, point, minimum = 1, first, 0
        elseif first >= 194 and first <= 223 then count, point, minimum = 2, first-192, 128
        elseif first >= 224 and first <= 239 then count, point, minimum = 3, first-224, 2048
        elseif first >= 240 and first <= 244 then count, point, minimum = 4, first-240, 65536
        else return nil end
        if i+count-1 > #raw then return nil end
        for j = 1, count-1 do
            local continuation = raw:byte(i+j)
            if continuation < 128 or continuation > 191 then return nil end
            point = point*64 + continuation-128
        end
        if point < minimum or point > 1114111 or (point >= 55296 and point <= 57343) then return nil end
        local character = raw:sub(i, i+count-1)
        local control = point < 32 or (point >= 127 and point <= 159)
            or (point >= 8203 and point <= 8207) or (point >= 8232 and point <= 8238)
            or (point >= 8294 and point <= 8297) or point == 65279
        out[#out+1] = (control or forbidden[character]) and ' ' or character
        i = i+count
    end
    local clean = table.concat(out):gsub('%s+', ' '):match('^%s*(.-)%s*$')
    if clean == '' or clean:lower() == '_total' or clean:lower() == 'idle' then return nil end
    return clean
end

local function validBytes(bytes)
    return type(bytes) == 'number' and bytes == bytes and bytes > 0
        and bytes <= MAX_INTEGER and bytes == math.floor(bytes)
end

function M.Format(samples, useMB, decimals, used)
    local unit, divisor = 'GB', 1000000000
    if tonumber(useMB) == 1 then unit, divisor = 'MB', 1000000 end
    decimals = tonumber(decimals) or 1
    if decimals ~= decimals or decimals == math.huge or decimals == -math.huge then decimals = 1 end
    decimals = math.max(0, math.min(2, math.floor(decimals)))
    local numberFormat = '%.'..decimals..'f'
    local result = {rows={}, state=''}
    local listed = 0
    local function display(bytes)
        local value = bytes/divisor
        local text = string.format(numberFormat,value)
        -- A positive reading below the selected display precision must not
        -- look like an actual zero-byte measurement.
        if text == string.format(numberFormat,0) then
            text = '<'..string.format(numberFormat,10^(-decimals))
        end
        return text..' '..unit
    end
    if type(samples) == 'table' then
        -- Preserve the provider's descending rank order; never re-rank separately
        -- read measures, which do not expose a common sample timestamp.
        for rank = 1, MAX_ROWS do
            local sample = samples[rank]
            if type(sample) == 'table' and validBytes(sample.bytes) then
                local name = literalName(sample.name)
                if name then
                    result.rows[#result.rows+1] = {name=name, text=display(sample.bytes)}
                    listed = listed + sample.bytes
                end
            end
        end
    end
    -- Missing ranks can mean no samples or unavailable counters, not measured zero.
    if #result.rows == 0 then result.state = 'No process data'
    -- Other: physical memory in use that the listed rows do not account for
    -- (other processes, shared pages, kernel and cache). An estimate, since
    -- the total and the ranks are sampled separately; never below zero.
    elseif validBytes(used) and used > listed then result.other = display(used-listed) end
    return result
end

return M
