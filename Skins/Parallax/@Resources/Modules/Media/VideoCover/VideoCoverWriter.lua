-- Original Parallax video cover state writer. Reads where Media drew its cover
-- and writes it, only when it changes, for the worker that floats the
-- picture-in-picture window there. It starts nothing and reads no other window.
local written

local HIDDEN = '0|0|0|0|0|0,0,0|0'

local function number(option)
    return tonumber(SKIN:ParseFormula(SKIN:ReplaceVariables(option)))
end

local function text(name)
    local measure = SKIN:GetMeasure(name)
    return measure and measure:GetStringValue() or ''
end

local function round(value)
    return math.floor(value + 0.5)
end

local function publish(state)
    if state == written then return end
    written = state
    SKIN:Bang('!WriteKeyValue', 'Variables', 'VideoCoverState', state,
        SKIN:GetVariable('@') .. 'Modules\\Media\\VideoCover\\VideoCoverState.inc')
end

-- May the cover be covered now? Two columns only (the one-column cover is too
-- small), a connected YouTube track, and not stood down for the Idle pause.
local function current()
    if SKIN:GetVariable('MediaStandby') == '1' or number('#MediaWide#') ~= 1 then return HIDDEN end
    local connection = SKIN:GetMeasure('MeasureConnection')
    if not connection or connection:GetValue() ~= 1 then return HIDDEN end
    if text('MeasurePlayer') ~= 'YouTube' or not text('MeasureTitle'):find('%S') then return HIDDEN end
    local cover = SKIN:GetMeter('MeterCoverPlaceholder')
    local radius = number('#MediaCoverRadius#')
    if not cover or not radius or cover:GetW() <= 0 then return HIDDEN end
    local fill = SKIN:ReplaceVariables('#GraphBackgroundColor#'):gsub('%s', '')
    local zoom = SKIN:GetVariable('MediaCoverZoom') == '1' and 1 or 0
    return string.format('1|%d|%d|%d|%d|%s|%d', round(cover:GetX(true)), round(cover:GetY(true)),
        round(cover:GetW()), round(radius), fill, zoom)
end

function Initialize()
    written = nil
    -- A stood-down load pauses this script, so it says so here.
    if SKIN:GetVariable('MediaStandby') == '1' then publish(HIDDEN) end
end

function Update()
    local state = current()
    publish(state)
    return state:sub(1, 1) == '1' and 'shown' or 'hidden'
end
