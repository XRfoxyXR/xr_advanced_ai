-- Player affiliations only; does not change NPC-to-NPC relationships.
local F={}
XR_AI.PlayerFactions=F
local valid={default=true,combine=true,rebel=true,observer=true}
local saved=setmetatable({}, {__mode='k'})
function F.Get(p) return p:GetNW2String('XR_AI_Faction','default') end
function F.Desired(name,profile)
    if name=='observer' then return D_NU end
    if name=='combine' then return profile=='Rebel' and D_HT or D_LI end
    if name=='rebel' then return profile=='Rebel' and D_LI or D_HT end
end
local function apply(n,p,d)
    if not IsValid(n) or not IsValid(p) then return end
    local desired=XR_AI.Config.Enabled:GetBool() and F.Desired(F.Get(p),d.profile.name) or nil
    local records=saved[n]
    local old=records and records[p]
    if desired then
        if not records then records=setmetatable({}, {__mode='k'}); saved[n]=records end
        if not old then
            local disposition,priority=n:Disposition(p)
            old={disposition=disposition or D_NU,priority=priority or 0}; records[p]=old
        end
        if n:Disposition(p)~=desired then n:AddEntityRelationship(p,desired,99) end
        if desired~=D_HT then
            if d.memory then d.memory[p]=nil end
            if d.target==p then d.target=nil end
            if n:GetEnemy()==p or n:HasEnemyMemory(p) then n:ClearEnemyMemory(p) end
        end
    elseif old then
        -- Source does not expose removal of individual relationship overrides.
        n:AddEntityRelationship(p,old.disposition,99)
        records[p]=nil
        if old.disposition~=D_HT then
            if d.memory then d.memory[p]=nil end
            if d.target==p then d.target=nil end
            if n:GetEnemy()==p or n:HasEnemyMemory(p) then n:ClearEnemyMemory(p) end
        end
    end
end
function F.ApplyPlayer(p)
    if not IsValid(p) then return end
    for n,d in pairs(XR_AI.NPCs or {}) do apply(n,p,d) end
end
function F.ApplyNPC(n,d)
    for _,p in ipairs(player.GetAll()) do apply(n,p,d) end
end
function F.Set(p,name)
    if not IsValid(p) or not p:IsPlayer() or not valid[name] then return false end
    if XR_AI.Observer and XR_AI.Observer.Active(p) and name~='observer' then return false end
    local old=F.Get(p)
    p:SetNW2String('XR_AI_Faction',name)
    F.ApplyPlayer(p)
    if XR_AI.PlayerSquads then XR_AI.PlayerSquads.FactionChanged(p,old,name) end
    if XR_AI.TelemetryPlayerFaction then XR_AI.TelemetryPlayerFaction(p,old,name) end
    return true
end
concommand.Add('xr_ai_player_faction',function(p,_,args)
    if not IsValid(p) or not p:IsPlayer() then return end
    local name=args[1]
    if not valid[name] then p:ChatPrint('[XR AI] default / combine / rebel / observer'); return end
    if F.Set(p,name) then p:ChatPrint('[XR AI] Фракция: '..name) end
end)
hook.Add('PlayerSpawn','XR_AI.FactionRespawn',function(p)
    timer.Simple(0.1,function() if IsValid(p) then F.ApplyPlayer(p) end end)
end)
hook.Add('PostCleanupMap','XR_AI.FactionCleanup',function()
    for _,p in ipairs(player.GetAll()) do F.Set(p,'default') end
end)
cvars.AddChangeCallback('xr_ai_enabled',function()
    timer.Simple(0,function() for _,p in ipairs(player.GetAll()) do F.ApplyPlayer(p) end end)
end,'XR_AI.FactionEnabled')
-- Refresh for late spawns / engine changes; only enrolled players or existing overrides.
timer.Create('XR_AI.FactionRefresh',1,0,function()
    for _,p in ipairs(player.GetAll()) do
        if F.Get(p)~='default' then F.ApplyPlayer(p) end
    end
end)
