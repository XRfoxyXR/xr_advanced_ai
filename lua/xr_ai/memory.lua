function XR_AI.Event(data, message)
    if XR_AI.TelemetryEvent then XR_AI.TelemetryEvent(data, message) end
    data.events = data.events or {}
    table.insert(data.events, 1, string.format("%.1f: %s", XR_AI.Now(), message))
    if #data.events > 12 then table.remove(data.events) end
    if XR_AI.Config.Log:GetBool() then print("[XR AI] " .. data.id .. " " .. message) end
end

function XR_AI.Remember(data, ent, pos, now)
    data.memory[ent] = {pos = Vector(pos.x, pos.y, pos.z), time = now}
end

function XR_AI.Prune(data, now)
    for ent, record in pairs(data.memory) do
        if not IsValid(ent) or ent:Health() <= 0 or now - record.time > (data.skills and data.skills.memoryDuration or XR_AI.Config.MemoryDuration) then
            data.memory[ent] = nil
        end
    end
    if data.heard and now - data.heard.time > XR_AI.Config.HearingDuration then data.heard = nil; data.soundPriority=nil end
end
