-- Group leadership is independent of class and specialization. No tactical orders yet.
local L={}
XR_AI.Leadership=L
local function active(n,g)
    local d=XR_AI.NPCs[n]
    return IsValid(n) and d and n:Health()>0 and g.members[n] and d.groupId==g.id
end
function L.Score(d)
    local p=d.personality
    return math.Clamp(0.35*(d.skills and d.skills.training or 0.5)+0.30*p.discipline+0.20*p.courage+0.15*p.survival,0,1)
end
local function setRole(n,d,g,role)
    local old=d.commandRole or 'independent'
    local oldGroup=d.commandGroup
    d.commandRole=role; d.commandGroup=g and g.id or nil
    if old~=role or oldGroup~=d.commandGroup then
        if XR_AI.TelemetryLeadership then XR_AI.TelemetryLeadership(n,d,old,oldGroup) end
        if old~=role then XR_AI.Event(d,'command role: '..old..' -> '..role) end
    end
end
function L.Clear(n,d)
    setRole(n,d,nil,'independent')
end
function L.Update(g)
    local list={}
    for n in pairs(g.members) do if active(n,g) then list[#list+1]=n end end
    table.sort(list,function(a,b)
        local sa,sb=L.Score(XR_AI.NPCs[a]),L.Score(XR_AI.NPCs[b])
        if sa==sb then return a:EntIndex()<b:EntIndex() end
        return sa>sb
    end)
    local function valid(n) return n~=nil and active(n,g) end
    local function preferred(role,exclude)
        for _,n in ipairs(list) do
            if n~=exclude and XR_AI.NPCs[n].commandPreference==role then return n end
        end
    end
    local function best(exclude)
        for _,n in ipairs(list) do if n~=exclude then return n end end
    end
    local commander=preferred('commander')
    if not commander and valid(g.commander) and not XR_AI.NPCs[g.commander].commandDemote then commander=g.commander end
    if not commander and valid(g.deputy) then commander=g.deputy end
    if not commander then commander=best(preferred('deputy')) or list[1] end
    local deputy=preferred('deputy',commander)
    if not deputy and valid(g.deputy) and g.deputy~=commander then deputy=g.deputy end
    deputy=deputy or best(commander)
    g.commander=commander; g.deputy=deputy
    for _,n in ipairs(list) do XR_AI.NPCs[n].commandDemote=nil end
    for _,n in ipairs(list) do
        setRole(n,XR_AI.NPCs[n],g,n==commander and 'commander' or n==deputy and 'deputy' or 'member')
    end
    if g.summary then
        g.summary.commander=commander and commander:EntIndex() or nil
        g.summary.deputy=deputy and deputy:EntIndex() or nil
        g.summary.leadership=commander and L.Score(XR_AI.NPCs[commander]) or 0
    end
end
function L.Snapshot(d)
    local g=XR_AI.GroupSnapshot(d)
    return {role=g and d.commandGroup==g.id and d.commandRole or 'independent',preference=d.commandPreference or 'auto',score=L.Score(d),commander=g and g.commander,deputy=g and g.deputy}
end
concommand.Add('xr_ai_command_role',function(ply,_,args)
    if not IsValid(ply) or not ply:IsAdmin() then return end
    local n=ply:GetEyeTrace().Entity
    local d=XR_AI.NPCs[n]
    local role=args[1]
    if not IsValid(n) or not d or n:Health()<=0 or (role~='auto' and role~='commander' and role~='deputy') then
        ply:ChatPrint('[XR AI] Aim at a living registered NPC; use auto, commander or deputy.'); return
    end
    -- Preferences can be set while paused; elections wait until group updates resume.
    if role~='auto' then
        for other in pairs(XR_AI.GroupMembers(d)) do
            local od=XR_AI.NPCs[other]
            if other~=n and od and od.commandPreference==role then od.commandPreference=nil end
        end
    end
    d.commandPreference=role~='auto' and role or nil
    d.commandDemote=role=='deputy' and d.commandRole=='commander' or nil
    if XR_AI.TelemetryLeadership then XR_AI.TelemetryLeadership(n,d,d.commandRole,d.commandGroup,'preference') end
    ply:ChatPrint('[XR AI] '..d.id..': '..role..' (next active group update)')
end)
