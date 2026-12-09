-- Local social groups: observational summaries only; no combat orders.
local C=XR_AI.Config
local serial=0
local groups={}
local fixedSerial=0
local function fixedID() fixedSerial=fixedSerial+1; return "Squad-"..fixedSerial end
function XR_AI.NewFixedSquadID() return fixedID() end
local function newGroup(profile, fixed)
    serial=serial+1
    local g={id=fixed or (profile.."-"..serial),profile=profile,serial=serial,members={},fixed=fixed~=nil}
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
-- Explicit membership is session-local and survives distance and module toggles.
function XR_AI.SetFixedSquad(npc,id,reason)
    local d=XR_AI.NPCs[npc]
    if not active(npc,d) then return false end
    local old=d.fixedSquad
    if old==id then return true end
    local g=groups[d.groupId or ""]
    if g then g.members[npc]=nil end
    d.fixedSquad=id; d.groupId=nil; d.squadOrder=nil
    if XR_AI.Leadership then XR_AI.Leadership.Clear(npc,d) end
    if XR_AI.TelemetryMembership then XR_AI.TelemetryMembership(npc,d,old,reason) end
    return true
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
    g.summary={mode=g.fixed and "fixed" or "dynamic",id=g.id, faction=g.profile=="Rebel" and "Resistance" or "Combine", count=n,health=h/math.max(1,n),fatigue=f/math.max(1,n),sounds=table.Count(sounds),members=ids}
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
        if XR_AI.Sandbox then XR_AI.Sandbox.BeginGroupCycle({}) end
        groups={}
        return
    end
    local now=XR_AI.Now()
    local anchors={}
    for id,g in pairs(groups) do
        local anchor
        for npc in pairs(g.members) do
            local d=XR_AI.NPCs[npc]
            if active(npc,d) and d.groupId==id and (g.fixed and d.fixedSquad==id or not g.fixed and not d.fixedSquad) then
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
        if d.fixedSquad then
            if not g or g.id~=d.fixedSquad then
                if g then g.members[npc]=nil end
                g=groups[d.fixedSquad] or newGroup(d.profile.name,d.fixedSquad)
                d.groupId=g.id
            end
            g.members[npc]=true
        elseif not anchor or npc:GetPos():DistToSqr(anchor:GetPos())>(C.GroupRadius*1.35)^2 or not compatible(npc,anchor) then
            if g then g.members[npc]=nil end
            g=nil
            local best=C.GroupRadius^2
            for id,a in pairs(anchors) do
                local candidate=groups[id]
                local distance=npc:GetPos():DistToSqr(a:GetPos())
                if candidate and not candidate.fixed and candidate.profile==d.profile.name and distance<best and compatible(npc,a) then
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
        if groups[a.id] and not a.fixed and IsValid(anchor) and a.members[anchor] then
            for j=i+1,#ordered do
                local b=ordered[j]
                if groups[b.id] and not b.fixed and a.profile==b.profile then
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
    local live={}
    for _,g in pairs(groups) do live[#live+1]=g end
    table.sort(live,function(a,b) return a.serial<b.serial end)
    for _,g in ipairs(live) do summarize(g,now); XR_AI.Leadership.Update(g);
        local separated={}
        if IsValid(g.commander) then
            for n in pairs(g.members) do
                if n:GetPos():DistToSqr(g.commander:GetPos())>C.GroupRadius^2 then separated[#separated+1]=n:EntIndex() end
            end
        end
        table.sort(separated); g.summary.separated=separated; g.summary.separatedCount=#separated
        if XR_AI.PositionReservation then g.summary.spatial=XR_AI.PositionReservation.Summary(g,now) end
    end
    if XR_AI.Sandbox then XR_AI.Sandbox.BeginGroupCycle(groups) end
    for _,g in ipairs(live) do
        if C.SquadTasks:GetBool() then XR_AI.SquadTasks.Update(g,now) else g.task=nil; if XR_AI.Sandbox then XR_AI.Sandbox.ClearGoal(g,'SQUAD_TASKS_DISABLED') end; for n in pairs(g.members) do local d=XR_AI.NPCs[n]; if d then d.squadOrder=nil end end end
    end
end
timer.Create("XR_AI.Groups",1,0,update)

-- Selection is per administrator; no client-supplied arbitrary group IDs.
local selected={}
concommand.Add("xr_ai_squad_membership",function(ply,_,args)
    if not IsValid(ply) or not ply:IsAdmin() then return end
    local function msg(s) ply:ChatPrint("[XR AI] "..s) end
    local op=args[1]
    local n=ply:GetEyeTrace().Entity; local d=XR_AI.NPCs[n]
    if not active(n,d) then msg("Наведи прицел на живого NPC.") return end
    if op=="lock" then
        if d.fixedSquad then selected[ply]=d.fixedSquad; msg("Выбран "..d.fixedSquad); return end
        local id=fixedID(); local members={n}
        for other in pairs(XR_AI.GroupMembers(d)) do
            if other~=n and active(other,XR_AI.NPCs[other]) and not XR_AI.NPCs[other].fixedSquad and compatible(n,other) then members[#members+1]=other end
        end
        -- Preserve the current leadership when locking a dynamic group.
        local g=groups[d.groupId or ""]
        if g and IsValid(g.commander) then
            local cd=XR_AI.NPCs[g.commander]; if cd then cd.commandPreference="commander" end
            local dd=XR_AI.NPCs[g.deputy]; if dd then dd.commandPreference="deputy" end
        end
        for _,other in ipairs(members) do XR_AI.SetFixedSquad(other,id,"lock") end
        selected[ply]=id; msg("Закреплён "..id..": "..#members.." NPC.")
    elseif op=="select" then
        if not d.fixedSquad then msg("Сначала закрепи отряд.") return end
        selected[ply]=d.fixedSquad; msg("Выбран "..d.fixedSquad)
    elseif op=="join" then
        local id=selected[ply]; if not id then msg("Сначала выбери постоянный отряд.") return end
        if d.fixedSquad==id then msg("NPC уже в этом отряде.") return end
        local found=false
        for other,od in pairs(XR_AI.NPCs) do
            if active(other,od) and od.fixedSquad==id then
                if not compatible(n,other) then msg("Несовместимое подразделение или отношение.") return end
                found=true
            end
        end
        if not found then selected[ply]=nil; msg("Отряд больше не существует.") return end
        d.commandPreference=nil
        XR_AI.SetFixedSquad(n,id,"join"); msg("NPC присоединён к "..id)
    elseif op=="leave" then
        if not d.fixedSquad then msg("NPC уже в динамическом режиме.") return end
        d.commandPreference=nil
        XR_AI.SetFixedSquad(n,nil,"leave"); msg("NPC возвращён в динамический режим.")
    else msg("lock / select / join / leave") end
end)
hook.Add("PlayerDisconnected","XR_AI.FixedSelection",function(ply) selected[ply]=nil end)
