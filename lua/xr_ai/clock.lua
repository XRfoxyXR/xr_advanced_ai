-- Simulation clock freezes while native AI is disabled. Wall-clock telemetry remains independent.
local offset, frozenAt = 0, nil
function XR_AI.IsPaused()
    local cv=GetConVar("ai_disabled")
    return cv and cv:GetBool() or false
end
local function sync()
    local now=CurTime()
    if XR_AI.IsPaused() then
        frozenAt=frozenAt or now
    elseif frozenAt then
        offset=offset+math.max(0,now-frozenAt)
        frozenAt=nil
    end
    return (frozenAt or now)-offset
end
function XR_AI.Now() return sync() end
cvars.AddChangeCallback("ai_disabled",function() sync() end,"XR_AI.Clock")
sync()
