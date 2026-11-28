-- Original Parallax cover preview: shows three still frames of the playing
-- YouTube video in turn, one per provider tick. WebParser measures do the
-- downloading; this script names the video and chooses the frame.
local FRAMES = 3
local video, ready, tick, shown

local function text(name)
    local measure = SKIN:GetMeasure(name)
    return measure and measure:GetStringValue() or ''
end

local function number(name)
    local measure = SKIN:GetMeasure(name)
    return measure and measure:GetValue() or 0
end

-- The id in a YouTube thumbnail address, or nil for anything else.
function VideoId(address)
    local id = (address or ''):match('^https://i%d?%.ytimg%.com/vi[_%a]*/([%w_%-]+)/')
    if id and #id == 11 then return id end
    return nil
end

local function playing()
    if number('MeasureConnection') ~= 1 or text('MeasurePlayer') ~= 'YouTube' then return nil, false end
    return VideoId(text('MeasureCoverAddress')), number('MeasureState') == 1
end

local function show(frame)
    if frame == shown then return end
    shown = frame
    if frame then
        SKIN:Bang('!SetOption', 'MeterCoverPreview', 'ImageName', text('MeasurePreviewFrame' .. frame))
        SKIN:Bang('!ShowMeter', 'MeterCoverPreview')
    else
        SKIN:Bang('!HideMeter', 'MeterCoverPreview')
    end
    SKIN:Bang('!UpdateMeter', 'MeterCoverPreview')
    SKIN:Bang('!Redraw')
end

local function request(id)
    video, ready, tick = id, {}, 0
    show(nil)
    for frame = 1, FRAMES do
        local measure = 'MeasurePreviewFrame' .. frame
        if id then
            SKIN:Bang('!SetOption', measure, 'URL', 'https://i.ytimg.com/vi/' .. id .. '/mq' .. frame .. '.jpg')
            SKIN:Bang('!EnableMeasure', measure)
            SKIN:Bang('!UpdateMeasure', measure)
            SKIN:Bang('!CommandMeasure', measure, 'Update')
        else
            SKIN:Bang('!DisableMeasure', measure)
        end
    end
end

-- A download finished (each measure's FinishAction).
function Ready(frame)
    if video then ready[frame] = true end
end

function Initialize()
    video, ready, tick, shown = nil, {}, 0, nil
end

function Update()
    local id, moving = playing()
    if id ~= video then request(id) end
    if not video or not moving then
        show(nil)
        return 'still'
    end
    local available = {}
    for frame = 1, FRAMES do
        if ready[frame] then available[#available + 1] = frame end
    end
    if #available == 0 then
        show(nil)
        return 'waiting'
    end
    tick = tick % #available + 1
    -- The same path can hold a new picture, so a lone frame is shown once.
    show(available[tick])
    return 'frame ' .. available[tick]
end
