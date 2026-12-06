-- Player authority is separate from the NPC acting leader; server owns all commands.
local P={}
XR_AI.PlayerCommand=P
local C=XR_AI.Config
local owners, intents, limits={},{},{}
local function emit(p,id,event,detail)
 if XR_AI.TelemetryPlayerCommand then XR_AI.TelemetryPlayerCommand(p,id,event,detail) end
end
local function valid(p,id)
 if not IsValid(p) or not p:IsPlayer() or not p:Alive() or XR_AI.PlayerSquads.Get(p)~=id then return false end
 if not C.Enabled:GetBool() or not C.Groups:GetBool() or not C.SquadTasks:GetBool() then return false end
 local f=XR_AI.PlayerFactions.Get(p)
 if f~='combine' and f~='rebel' then return false end
 for n,d in pairs(XR_AI.NPCs or {}) do
  if IsValid(n) and n:Health()>0 and d.fixedSquad==id and d.groupId==id and XR_AI.PlayerFactions.Desired(f,d.profile.name)==D_LI then return true end
 end
 return false
end
function P.Owner(id)
 local p=owners[id or '']; if p and valid(p,id) then return p end
end
function P.Release(p,reason)
 for id,owner in pairs(owners) do
  if owner==p then owners[id]=nil; intents[id]=nil; if IsValid(p) then p:SetNW2Bool('XR_AI_PlayerCommander',false) end; emit(p,id,'released',{reason=reason}) end
 end
end
function P.Claim(p)
 local id=XR_AI.PlayerSquads.Get(p)
 if not id or not valid(p,id) or XR_AI.IsPaused() then return false,'Нет доступного союзного отряда.' end
 if P.Owner(id)==p then return true,'Ты уже командир.' end
 if P.Owner(id) then return false,'Отряд уже под командованием другого игрока.' end
 if owners[id] then P.Release(owners[id],'invalid') end
 if XR_AI.Observer and XR_AI.Observer.Owner(id) then XR_AI.Observer.Release(XR_AI.Observer.Owner(id),id,'member_claim') end
 P.Release(p,'transfer'); owners[id]=p; p:SetNW2Bool('XR_AI_PlayerCommander',true)
 if XR_AI.PlayerOrders then XR_AI.PlayerOrders.Clear(p,'player_command') end
 emit(p,id,'claimed',{}); return true,'Командование принято. NPC остаётся полевым помощником.'
end
function P.Set(p,kind,target)
 local id=XR_AI.PlayerSquads.Get(p)
 if not id or P.Owner(id)~=p or XR_AI.IsPaused() then return false,'Нет полномочий или ИИ на паузе.' end
 if kind=='auto' then intents[id]=nil
 elseif kind=='regroup' or kind=='hold' or kind=='investigate' then
  if kind=='investigate' and not target then return false,'Наведи прицел на доступную точку мира.' end
  intents[id]={kind=kind,target=target,issued=XR_AI.Now()}
 else return false,'Неизвестный приказ.' end
 emit(p,id,'intent',{kind=kind,target=target and {x=target.x,y=target.y,z=target.z}}); return true,'Задача: '..kind
end
function P.Intent(id)
 local p=P.Owner(id); if not p then return nil end
 return intents[id],p
end
function P.Snapshot(id)
 local p=P.Owner(id); if not p then return nil end
 local i=intents[id]; return {player=p:EntIndex(),kind=i and i.kind or 'auto',target=i and i.target and {x=i.target.x,y=i.target.y,z=i.target.z}}
end
concommand.Add('xr_ai_player_command',function(p,_,args)
 if not IsValid(p) or not p:IsPlayer() then return end
 local now=CurTime(); if now<(limits[p] or 0) then return end; limits[p]=now+0.25
 local op=args[1]; local ok,msg
 if op=='claim' then ok,msg=P.Claim(p)
 elseif op=='release' then P.Release(p,'voluntary'); ok,msg=true,'Командование возвращено NPC.'
 elseif op=='investigate' then
  local tr=p:GetEyeTrace(); local target=tr.Hit and not tr.HitSky and tr.HitPos or nil
  if target and target:DistToSqr(p:GetPos())>4000^2 then target=nil end
  ok,msg=P.Set(p,op,target)
 else ok,msg=P.Set(p,op) end
 p:ChatPrint('[XR AI] '..msg)
end)
timer.Create('XR_AI.PlayerCommand',0.5,0,function()
 for id,p in pairs(owners) do if not valid(p,id) then P.Release(p,'invalid') end end
end)
hook.Add('PlayerDeath','XR_AI.CommandDeath',function(p) P.Release(p,'dead') end)
hook.Add('PlayerDisconnected','XR_AI.CommandDisconnect',function(p) P.Release(p,'disconnect'); limits[p]=nil end)
hook.Add('PostCleanupMap','XR_AI.CommandCleanup',function() for _,p in pairs(owners) do P.Release(p,'cleanup') end end)
