-- Local social groups: observational summaries only; no combat orders.
local C=XR_AI.Config
local serial=0
local groups={}
local function newGroup(profile)
    serial=serial+1
    local g={id=profile.."-"..serial,profile=profile,serial=serial,members={}}
    groups[g.id]=g
    return g
end
local function active(npc,data)
    return IsValid(npc) and npc:Health()>0 and data~=nil
end
-- Same supported profile can group even if Source reports neutral relations.
local function compatible(a,b)
    if a==b then return true end
    local x,y=XR_AI.NPCs[a],XR_AI.NPCs[b]
    if not x or not y or x.profile.name~=y.profile.name then return false end
    local ab,ba=a:Disposition(b),b:Disposition(a)
    return ab~=D_HT and ba~=D_HT and ab~=D_FR and ba~=D_FR
end
local function summarize(g,now)
    local n,h,f=0,0,0
    local sounds={}
    for npc in pairs(g.members) do
        local d=XR_AI.NPCs[npc]
        if active(npc,d) then
            n=n+1
            h=h+math.Clamp(npc:Health()/math.max(1,npc:GetMaxHealth()),0,1)
            f=f+(d.motivation and d.motivation.fatigue or 0)
            if d.heard and now-d.heard.time<=C.HearingDuration then sounds[d.heard]=true end
        end
    end
    local ids={}
    for npc in pairs(g.members) do ids[#ids+1]=npc:EntIndex() end
    table.sort(ids)
    g.summary={id=g.id, faction=g.profile=="Rebel" and "Resistance" or "Combine", count=n,health=h/math.max(1,n),fatigue=f/math.max(1,n),sounds=table.Count(sounds),members=ids}
end
function XR_AI.GroupSnapshot(data)
    if not C.Groups:GetBool() then return nil end
    local g=groups[data.groupId or ""]
    return g and g.summary or nil
end
function XR_AI.GroupMembers(data)
    local g=groups[data.groupId or ""]
    return g and g.members or {}
end
local function update()
    if XR_AI.IsPaused() then return end
    if not C.Enabled:GetBool() or not C.Groups:GetBool() then
        for npc,d in pairs(XR_AI.NPCs or {}) do d.groupId=nil; d.squadOrder=nil; XR_AI.Leadership.Clear(npc,d) end
        groups={}
        return
    end
    local now=XR_AI.Now()
    local anchors={}
    for id,g in pairs(groups) do
        local anchor
        for npc in pairs(g.members) do
            local d=XR_AI.NPCs[npc]
            if active(npc,d) and d.groupId==id then
                if not anchor or npc:EntIndex()<anchor:EntIndex() then anchor=npc end
            else g.members[npc]=nil end
        end
        if anchor then anchors[id]=anchor else groups[id]=nil end
    end
    local list={}
    for npc,d in pairs(XR_AI.NPCs or {}) do if active(npc,d) then list[#list+1]=npc end end
    table.sort(list,function(a,b) return a:EntIndex()<b:EntIndex() end)
    for _,npc in ipairs(list) do
        local d=XR_AI.NPCs[npc]
        local g=groups[d.groupId or ""]
        local anchor=g and anchors[g.id]
        if not anchor or npc:GetPos():DistToSqr(anchor:GetPos())>(C.GroupRadius*1.35)^2 or not compatible(npc,anchor) then
            if g then g.members[npc]=nil end
            g=nil
            local best=C.GroupRadius^2
            for id,a in pairs(anchors) do
                local candidate=groups[id]
                local distance=npc:GetPos():DistToSqr(a:GetPos())
                if candidate and candidate.profile==d.profile.name and distance<best and compatible(npc,a) then
                    g,best=candidate,distance
                end
            end
            if not g then g=newGroup(d.profile.name); anchors[g.id]=npc end
            d.groupId=g.id
            g.members[npc]=true
        end
    end
    -- Merge existing nearby groups, preserving the older ID. Validate every
    -- member against the receiving anchor so that merging cannot stretch range.
    local ordered={}
    for id,g in pairs(groups) do
        if next(g.members)==nil then groups[id]=nil else ordered[#ordered+1]=g end
    end
    table.sort(ordered,function(a,b) return a.serial<b.serial end)
    for i,a in ipairs(ordered) do
        local anchor=anchors[a.id]
        if groups[a.id] and IsValid(anchor) and a.members[anchor] then
            for j=i+1,#ordered do
                local b=ordered[j]
                if groups[b.id] and a.profile==b.profile then
                    local ok=true
                    for npc in pairs(b.members) do
                        if not compatible(npc,anchor) or npc:GetPos():DistToSqr(anchor:GetPos())>C.GroupRadius^2 then ok=false; break end
                        for other in pairs(a.members) do if not compatible(npc,other) then ok=false; break end end
                        if not ok then break end
                    end
                    if ok then
                        for npc in pairs(b.members) do
                            a.members[npc]=true
                            XR_AI.NPCs[npc].groupId=a.id
                        end
                        groups[b.id]=nil
                    end
                end
            end
        end
    end
    for _,g in pairs(groups) do summarize(g,now); XR_AI.Leadership.Update(g); if C.SquadTasks:GetBool() then XR_AI.SquadTasks.Update(g,now) else g.task=nil; for n in pairs(g.members) do local d=XR_AI.NPCs[n]; if d then d.squadOrder=nil end end end end
end
timer.Create("XR_AI.Groups",1,0,update)
