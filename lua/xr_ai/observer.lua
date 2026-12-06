-- Server-owned observer mode and independent squad leases.
local O={}
XR_AI.Observer=O
local C=XR_AI.Config
local sessions,leases,limits={},{},{}
local director=CreateConVar('xr_ai_observer_director','1',FCVAR_ARCHIVE)
local allow=CreateConVar('xr_ai_observer_public','0',FCVAR_ARCHIVE)
util.AddNetworkString('XR_AI_ObserverList')
local function emit(p,id,event,detail)
 if XR_AI.TelemetryObserver then XR_AI.TelemetryObserver(p,id,event,detail) end
end
function O.Active(p) return sessions[p]~=nil end
function O.CanInteract(active,admin,mode,enabled)
 return active and admin and enabled and mode=='director'
end
function O.Interactive(p)
 return O.Active(p) and IsValid(p) and O.CanInteract(true,p:IsAdmin(),sessions[p].mode,director:GetBool())
end
function O.ToolAllowed(class) return class=='weapon_physgun' or class=='gmod_tool' or class=='weapon_physcannon' end
local function permitted(p) return IsValid(p) and p:IsPlayer() and p:Alive() and (p:IsAdmin() or allow:GetBool()) end
local function canControl(p) return O.Active(p) and permitted(p) and p:IsAdmin() and XR_AI.PlayerFactions.Get(p)=='observer' end
local function enabled() return C.Enabled:GetBool() and C.Groups:GetBool() and C.SquadTasks:GetBool() end
local function liveGroup(id)
 for n,d in pairs(XR_AI.NPCs or {}) do
  if IsValid(n) and n:Health()>0 and d.groupId==id then return XR_AI.GroupSnapshot(d) end
 end
end
function O.Release(p,id,reason)
 for k,l in pairs(leases) do
  if l.owner==p and (not id or id==k) then leases[k]=nil; emit(p,k,'released',{reason=reason}) end
 end
end
function O.Owner(id)
 local l=leases[id or '']; if l and canControl(l.owner) and enabled() and liveGroup(id) and not XR_AI.PlayerCommand.Owner(id) then return l.owner end
end
function O.Intent(id)
 local p=O.Owner(id); if p then return leases[id].intent,p end
end
function O.Snapshot(id)
 local p=O.Owner(id); if not p then return end
 local i=leases[id].intent
 return {player=p:EntIndex(),kind=i and i.kind or 'auto',pace=i and i.pace,target=i and i.target and {x=i.target.x,y=i.target.y,z=i.target.z},observer=true}
end
function O.Enter(p)
 if not permitted(p) or p:InVehicle() then return false,'Режим наблюдателя недоступен.' end
 if O.Active(p) then return true,'Ты уже наблюдатель.' end
 local s={mode=p:IsAdmin() and director:GetBool() and 'director' or 'spectator',faction=XR_AI.PlayerFactions.Get(p),move=p:GetMoveType(),position=p:GetPos(),angles=p:EyeAngles()}
 XR_AI.PlayerSquads.Leave(p,'observer'); XR_AI.PlayerCommand.Release(p,'observer'); XR_AI.PlayerOrders.Clear(p,'observer')
 XR_AI.PlayerFactions.Set(p,'observer'); sessions[p]=s
 p:SetNW2Bool('XR_AI_ObserverActive',true); p:SetMoveType(MOVETYPE_NOCLIP)
 emit(p,nil,'entered',{mode=s.mode}); return true,'Наблюдатель: свободный полёт.'
end
function O.Exit(p,reason,restore)
 local s=sessions[p]; if not s then return end
 sessions[p]=nil; O.Release(p,nil,reason)
 if IsValid(p) then
  p:SetNW2Bool('XR_AI_ObserverActive',false)
  if restore and p:Alive() then
   p:SetPos(s.position); p:SetEyeAngles(s.angles); p:SetMoveType(s.move)
  elseif p:Alive() and p:GetMoveType()==MOVETYPE_NOCLIP then p:SetMoveType(MOVETYPE_WALK) end
  XR_AI.PlayerFactions.Set(p,reason=='cleanup' and 'default' or s.faction)
 end
 emit(p,nil,'exited',{reason=reason})
end
function O.Set(p,id,kind,target,pace)
 pace=pace or 'auto'
 if pace~='auto' and pace~='walk' and pace~='run' then return false,'Недопустимый темп.' end
 if not canControl(p) or not enabled() or XR_AI.IsPaused() or not liveGroup(id) then return false,'Нет полномочий или отряд недоступен.' end
 if XR_AI.PlayerCommand.Owner(id) then return false,'Отряд под командованием участника.' end
 local owner=O.Owner(id)
 if owner and owner~=p then return false,'Отряд занят другим наблюдателем.' end
 if kind=='auto' then O.Release(p,id,'auto'); return true,'Автономное управление.' end
 if kind=='hold_here' then
  local sum,count=Vector(0,0,0),0
  for n,d in pairs(XR_AI.NPCs or {}) do if IsValid(n) and n:Health()>0 and d.groupId==id then sum=sum+n:GetPos(); count=count+1 end end
  if count==0 then return false,'Отряд пуст.' end
  target=sum/count; kind='secure'
 end
 if kind~='secure' and kind~='hold' and kind~='investigate' and kind~='regroup' and kind~='move' then return false,'Неизвестная задача.' end
 if kind~='hold' and (not target or not util.IsInWorld(target)) then return false,'Укажи точку на карте.' end
 leases[id]={owner=p,intent={kind=kind,pace=pace,target=target,issued=XR_AI.Now(),observer=true,radius=kind=='secure' and 256 or nil}}
 emit(p,id,'intent',{kind=kind,pace=pace,target=target and {x=target.x,y=target.y,z=target.z}})
 return true,'Задача '..kind..' для '..id
end
local function send(p)
 if not O.Active(p) or not permitted(p) then return end
 local rows,seen={},{}
 local positions={}
 if canControl(p) then
  for n,d in pairs(XR_AI.NPCs or {}) do
   if IsValid(n) and n:Health()>0 and d.groupId then
    local a=positions[d.groupId] or {sum=Vector(0,0,0),count=0}; positions[d.groupId]=a; a.sum=a.sum+n:GetPos(); a.count=a.count+1
   end
  end
 end
 for n,d in pairs(XR_AI.NPCs or {}) do
  local id=d.groupId
  if IsValid(n) and n:Health()>0 and id and not seen[id] then
   seen[id]=true; local g=XR_AI.GroupSnapshot(d)
   if g then rows[#rows+1]={id=id,faction=g.faction,count=g.count,mode=g.mode,task=g.task and g.task.state or '-',owner=XR_AI.PlayerCommand.Owner(id) and 'player' or O.Owner(id) and (O.Owner(id)==p and 'self' or 'observer') or 'auto'} end
  end
 end
 for _,r in ipairs(rows) do
  local a=positions[r.id]
  if a then
   local v=a.sum/a.count; r.pos={x=v.x,y=v.y,z=v.z}
   local snap=O.Snapshot(r.id); r.intent=snap and snap.kind; r.pace=snap and snap.pace; r.target=snap and snap.target
  end
 end
 table.sort(rows,function(a,b) return a.id<b.id end)
 -- Bound message size; positions are available only to admin observers.
 while #rows>128 do table.remove(rows) end
 net.Start('XR_AI_ObserverList'); net.WriteTable(rows); net.Send(p)
end
concommand.Add('xr_ai_observer',function(p,_,args)
 if not IsValid(p) or not p:IsPlayer() then return end
 local now=CurTime(); if now<(limits[p] or 0) then return end; limits[p]=now+0.25
 local op,id=args[1],args[2]; local ok,msg
 if op=='enter' then ok,msg=O.Enter(p)
 elseif op=='exit' then O.Exit(p,'voluntary',true); ok,msg=true,'Режим наблюдателя завершён.'
 elseif op=='mode' then
  if not O.Active(p) or not p:IsAdmin() or (id~='director' and id~='spectator') or (id=='director' and not director:GetBool()) then return end
  sessions[p].mode=id; emit(p,nil,'mode',{mode=id}); ok,msg=true,'Режим: '..id
 elseif op=='list' then send(p); return
 elseif type(id)=='string' and #id<=64 then
  local target
  if op=='regroup' or op=='investigate' or op=='move' or op=='secure' then local tr=p:GetEyeTrace(); if tr.Hit and not tr.HitSky and tr.HitPos:DistToSqr(p:GetPos())<=8000^2 then target=tr.HitPos end end
  ok,msg=O.Set(p,id,op,target)
 else ok,msg=false,'Выбери отряд.' end
 p:ChatPrint('[XR AI] '..msg); send(p)
end)
hook.Add('EntityTakeDamage','XR_AI.ObserverDamage',function(ent,dmg)
 if O.Active(ent) or O.Active(dmg:GetAttacker()) or O.Active(dmg:GetInflictor()) then return true end
end)
hook.Add('StartCommand','XR_AI.ObserverInput',function(p,cmd)
 if not O.Active(p) then return end
 local w=p:GetActiveWeapon(); local interactive=O.Interactive(p)
 if not interactive then cmd:RemoveKey(IN_USE) end
 if not interactive or not IsValid(w) or not O.ToolAllowed(w:GetClass()) then
  cmd:RemoveKey(IN_ATTACK); cmd:RemoveKey(IN_ATTACK2); cmd:RemoveKey(IN_RELOAD)
 end
end)
hook.Add('PlayerUse','XR_AI.ObserverUse',function(p) if O.Active(p) and not O.Interactive(p) then return false end end)
for _,event in ipairs({'CanTool','PhysgunPickup','GravGunPickupAllowed','GravGunPunt','PlayerSpawnProp','PlayerSpawnNPC','PlayerSpawnSENT','PlayerSpawnSWEP','PlayerSpawnVehicle','PlayerSpawnRagdoll','PlayerSpawnEffect','PlayerGiveSWEP'}) do
 hook.Add(event,'XR_AI.ObserverPermissions',function(p) if O.Active(p) and not O.Interactive(p) then return false end end)
end
hook.Add('PlayerNoClip','XR_AI.ObserverNoClip',function(p,desired) if O.Active(p) and not desired then return false end end)
hook.Add('PlayerDeath','XR_AI.ObserverDeath',function(p) O.Exit(p,'dead',false) end)
hook.Add('PlayerDisconnected','XR_AI.ObserverDisconnect',function(p) sessions[p]=nil; O.Release(p,nil,'disconnect'); limits[p]=nil end)
hook.Add('PostCleanupMap','XR_AI.ObserverCleanup',function() for p in pairs(sessions) do O.Exit(p,'cleanup',false) end end)
timer.Create('XR_AI.Observer',1,0,function()
 for p in pairs(sessions) do
  if not permitted(p) or XR_AI.PlayerFactions.Get(p)~='observer' then O.Exit(p,'invalid',true)
  else send(p) end
 end
 for id,l in pairs(leases) do if not O.Owner(id) then O.Release(l.owner,id,'invalid') end end
end)
