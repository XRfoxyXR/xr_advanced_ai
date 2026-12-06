-- Player membership is separate from NPC membership and never drives player movement.
local P={}
XR_AI.PlayerSquads=P
local memberships={}
local C=XR_AI.Config
util.AddNetworkString("XR_AI_PlayerSquadInfo")
local function send(p,s)
    net.Start("XR_AI_PlayerSquadInfo"); net.WriteTable(s or {}); net.Send(p)
end
local function active(n,d) return IsValid(n) and d and n:Health()>0 end
local function allied(p,n,d)
    local f=XR_AI.PlayerFactions.Get(p)
    return (f=='combine' or f=='rebel') and XR_AI.PlayerFactions.Desired(f,d.profile.name)==D_LI and n:Disposition(p)==D_LI
end
function P.Get(p) return memberships[p] end
local function change(p,id,reason)
    local old=memberships[p]
    if old~=id and XR_AI.PlayerOrders then XR_AI.PlayerOrders.Clear(p,reason) end
    if old~=id and XR_AI.PlayerCommand then XR_AI.PlayerCommand.Release(p,reason) end
    memberships[p]=id
    p:SetNW2String('XR_AI_PlayerSquad',id or '')
    send(p,nil)
    if old~=id and XR_AI.TelemetryPlayerSquad then XR_AI.TelemetryPlayerSquad(p,old,id,reason) end
end
function P.Leave(p,reason) if IsValid(p) then change(p,nil,reason or 'leave') end end
function P.FactionChanged(p,old,new) if old~=new then P.Leave(p,'faction_changed') end end
function P.Snapshot(p)
    local id=memberships[p]; if not id then return nil end
    local members,players={},{}
    local leader,deputy
    local near=0
    for n,d in pairs(XR_AI.NPCs or {}) do
        if active(n,d) and d.fixedSquad==id then
            members[#members+1]={id=n:EntIndex(),class=d.classID or n:GetClass(),role=d.commandRole or 'independent',specialization=d.specialization or 'generalist'}
            if d.commandGroup==id then if d.commandRole=='commander' then leader=n:EntIndex() elseif d.commandRole=='deputy' then deputy=n:EntIndex() end end
            if n:GetPos():DistToSqr(p:GetPos())<=C.GroupRadius^2 then near=near+1 end
        end
    end
    table.sort(members,function(a,b) return a.id<b.id end)
    for other,s in pairs(memberships) do if IsValid(other) and s==id then players[#players+1]=other:EntIndex() end end
    table.sort(players)
    return {id=id,members=members,players=players,commander=leader,deputy=deputy,near=near,playerCommand=XR_AI.PlayerCommand and XR_AI.PlayerCommand.Snapshot(id)}
end
function P.Refresh(p)
    local s=P.Snapshot(p); if not s then return end
    if #s.members==0 then P.Leave(p,'empty'); return end
    local f=XR_AI.PlayerFactions.Get(p)
    if f~='combine' and f~='rebel' then P.Leave(p,'faction_invalid'); return end
    for n,d in pairs(XR_AI.NPCs or {}) do
        if active(n,d) and d.fixedSquad==s.id and XR_AI.PlayerFactions.Desired(f,d.profile.name)~=D_LI then P.Leave(p,'faction_invalid'); return end
    end
    send(p,s)
end
function P.Join(p,n)
    if not IsValid(p) or not p:IsPlayer() or not p:Alive() then return false,'Игрок должен быть жив.' end
    if not C.Enabled:GetBool() or not C.Groups:GetBool() then return false,'Включи ИИ и группы.' end
    local d=(XR_AI.NPCs or {})[n]
    if not active(n,d) or not allied(p,n,d) then return false,'Нужен живой союзный NPC и выбранная фракция.' end
    if p:GetPos():DistToSqr(n:GetPos())>350^2 then return false,'Подойди ближе к NPC (350 units).' end
    if not d.fixedSquad then return false,'Сначала закрепи группу в меню Постоянные отряды.' end
    if memberships[p]~=d.fixedSquad then change(p,d.fixedSquad,'join') end
    P.Refresh(p)
    return true,'Ты вступил в '..d.fixedSquad
end
concommand.Add('xr_ai_player_squad',function(p,_,args)
    if not IsValid(p) or not p:IsPlayer() then return end
    if args[1]=='leave' then P.Leave(p); p:ChatPrint('[XR AI] Ты вне отряда.')
    elseif args[1]=='join' then local ok,msg=P.Join(p,p:GetEyeTrace().Entity); p:ChatPrint('[XR AI] '..msg)
    else p:ChatPrint('[XR AI] join / leave') end
end)
timer.Create('XR_AI.PlayerSquads',1,0,function()
    for p in pairs(memberships) do if IsValid(p) then P.Refresh(p) else memberships[p]=nil end end
end)
hook.Add('PlayerDisconnected','XR_AI.PlayerSquadDisconnect',function(p) memberships[p]=nil end)
hook.Add('PostCleanupMap','XR_AI.PlayerSquadCleanup',function() for p in pairs(memberships) do if IsValid(p) then P.Leave(p,'cleanup') else memberships[p]=nil end end end)
