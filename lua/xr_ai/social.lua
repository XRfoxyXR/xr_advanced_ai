-- Social signals for simulated NPC mood; no shared targeting or combat orders.
local C=XR_AI.Config
local function enabled()
    return C.Enabled:GetBool() and C.Groups:GetBool() and C.Social:GetBool()
end
local function clamp(v) return math.Clamp(v,0,1) end
hook.Add("OnNPCKilled","XR_AI.SocialLoss",function(victim)
    if not enabled() or XR_AI.IsPaused() then return end
    -- Core may remove the victim first: membership persists until group tick.
    for npc,d in pairs(XR_AI.NPCs or {}) do
        if npc~=victim and IsValid(npc) and npc:Health()>0 and XR_AI.GroupMembers(d)[victim]
            and npc:GetPos():DistToSqr(victim:GetPos())<=C.GroupRadius^2 and npc:Visible(victim) then
            d.socialLoss=clamp((d.socialLoss or 0)+0.65)
            XR_AI.Event(d,"social: witnessed ally loss")
        end
    end
end)
function XR_AI.UpdateSocial(npc,data,now)
    if not enabled() then data.social=nil; data.socialLoss=nil; data.socialTime=nil; return end
    local dt=math.Clamp(now-(data.socialTime or now),0,1)
    data.socialTime=now
    data.socialLoss=(data.socialLoss or 0)*math.exp(-dt/25)
    local peers,stress,alert,reports=0,0,0,0
    local events={}
    for other in pairs(XR_AI.GroupMembers(data)) do
        if other~=npc and IsValid(other) and other:Health()>0 and npc:GetPos():DistToSqr(other:GetPos())<=C.GroupRadius^2 then
            local d=XR_AI.NPCs[other]
            if d then
                peers=peers+1
                stress=stress+(d.motivation and d.motivation.stress or 0)
                local h=d.heard
                -- Only original sound observations; never relay a report again.
                if h and now-h.time>=0.5 and now-h.time<=C.HearingDuration and not events[h] then
                    events[h]=true; reports=reports+1
                    local trust=clamp(0.7*(1-(now-h.time)/C.HearingDuration))
                    alert=math.max(alert,trust*(d.soundPriority or 0)/100)
                end
            end
        end
    end
    local g=XR_AI.GroupSnapshot(data)
    local commandSupport=0
    if g and g.commander and g.count>1 then
        for other in pairs(XR_AI.GroupMembers(data)) do
            if other~=npc and IsValid(other) and other:Health()>0 and other:EntIndex()==g.commander and npc:GetPos():DistToSqr(other:GetPos())<=C.GroupRadius^2 then
                commandSupport=g.leadership or 0
            end
        end
    end
    data.social={commandSupport=commandSupport,support=clamp(peers/3),loss=data.socialLoss,peerStress=stress/math.max(peers,1),alert=alert,reports=reports,peers=peers}
end
