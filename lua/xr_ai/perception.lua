local C = XR_AI.Config
local cosine = math.cos(math.rad(C.FOV / 2))
XR_AI.Sounds = {}
local lastSound = {}
hook.Add("EntityEmitSound", "XR_AI.Hearing", function(info)
    if not C.Enabled:GetBool() or XR_AI.IsPaused() then return end
    local name = string.lower(info.SoundName or "")
    local kind
    if name:find("explode", 1, true) or name:find("explosion", 1, true) then kind = "explosion"
    elseif info.Channel == CHAN_WEAPON or name:find("weapons/", 1, true) then kind = "weapon"
    elseif name:find("footstep", 1, true) then kind = "step" end
    if not kind then return end
    local source = info.Entity
    if IsValid(source) and source:IsWeapon() and IsValid(source:GetOwner()) then source = source:GetOwner() end
    local pos = info.Pos or (IsValid(source) and source:GetPos())
    if not isvector(pos) then return end
    local now = XR_AI.Now()
    local key = IsValid(source) and source:EntIndex() or -1
    key = tostring(key) .. kind
    if lastSound[key] and now - lastSound[key] < 0.2 then return end
    lastSound[key] = now
    local radius = math.Clamp((info.SoundLevel or 75) * 12, 150, 1800)
    table.insert(XR_AI.Sounds, {source=source, pos=Vector(pos.x,pos.y,pos.z), kind=kind, radius=radius, time=now})
    if #XR_AI.Sounds > 64 then table.remove(XR_AI.Sounds,1) end
end)

function XR_AI.CleanSounds(now)
    for i = #XR_AI.Sounds, 1, -1 do
        if now - XR_AI.Sounds[i].time > C.HearingDuration then table.remove(XR_AI.Sounds,i) end
    end
    for key, t in pairs(lastSound) do if now-t > 10 then lastSound[key]=nil end end
end

function XR_AI.IsHostile(npc, ent)
    if not IsValid(ent) or ent:Health()<=0 or npc:Disposition(ent)~=D_HT then return false end
    local ignore=GetConVar("ai_ignoreplayers")
    return not (ent:IsPlayer() and ignore and ignore:GetBool())
end
function XR_AI.Perceive(npc, data, now)
    local eye = npc:EyePos()
    local sightRange = data.skills and data.skills.sightRange or C.SightRange
    local forward = npc:EyeAngles():Forward()
    local nearest, nearestDist
    data.visibleCount = 0
    for _, ent in ipairs(ents.FindInSphere(eye, sightRange)) do
        if ent ~= npc and (ent:IsNPC() or ent:IsPlayer()) and XR_AI.IsHostile(npc, ent) then
            local pos = ent:WorldSpaceCenter()
            local delta = pos - eye
            local dist = delta:LengthSqr()
            if dist <= sightRange^2 and (dist < 1 or forward:Dot(delta:GetNormalized()) >= cosine) and npc:Visible(ent) then
                XR_AI.Remember(data, ent, pos, now)
                data.visibleCount = data.visibleCount + 1
                if not nearestDist or dist < nearestDist then nearest, nearestDist = ent, dist end
            end
        end
    end
    data.target = nearest
    local best, bestScore
    local weights={step=30, weapon=60, explosion=85}
    data.habituation=data.habituation or {}
    for i = #XR_AI.Sounds, 1, -1 do
        local event=XR_AI.Sounds[i]
        if event.time <= (data.soundCursor or -1) then break end
        if event.source ~= npc and now-event.time <= C.HearingDuration and eye:DistToSqr(event.pos) <= (event.radius*(data.skills and data.skills.hearingScale or 1))^2 then
            local key=event.kind..":"..tostring(IsValid(event.source) and event.source:EntIndex() or -1)
            local h=data.habituation[key]
            local repeats=h and now-h.time<10 and h.count or 0
            local score=weights[event.kind]-math.min(24,repeats*6)
            if not bestScore or score>bestScore then best,bestScore=event,score; data.pendingSoundKey=key end
        end
    end
    data.soundCursor=now-0.001
    for key,h in pairs(data.habituation) do if now-h.time>10 then data.habituation[key]=nil end end
    if best then
        local key=data.pendingSoundKey
        local h=data.habituation[key]
        if not h or now-h.time>=2 then
            local count=h and h.count or 0
            data.habituation[key]={time=now,count=math.min(4,count+1)}
            if not data.heard or bestScore >= (data.soundPriority or 0)-10 then
                data.heard=best
                data.soundPriority=bestScore
                XR_AI.Event(data,"sound: "..best.kind)
            end
        end
    end
end
