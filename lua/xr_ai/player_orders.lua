-- Server-authoritative individual player orders; never controls player input.
local O={}
XR_AI.PlayerOrders=O
local C=XR_AI.Config
local orders,limits={},{}
local serial=0
util.AddNetworkString('XR_AI_PlayerOrder')
local function snapshot(p)
 local o=orders[p]; if not o then return nil end
 return {id=o.id,group=o.group,leader=o.leader,kind=o.kind,status=o.status,target=o.target,source=o.source,reason=o.reason,remaining=math.max(0,math.ceil(o.deadline-XR_AI.Now()))}
end
O.Snapshot=snapshot
local function send(p)
 if not IsValid(p) then return end
 net.Start('XR_AI_PlayerOrder'); net.WriteTable(snapshot(p) or {}); net.Send(p)
end
local function emit(p,event)
 if XR_AI.TelemetryPlayerOrder then XR_AI.TelemetryPlayerOrder(p,event,snapshot(p)) end
end
function O.Clear(p,reason)
 if orders[p] then
  local o=orders[p]
  if o.status=='pending' or o.status=='accepted' then o.status='cancelled'; o.reason=reason; emit(p,'cancelled') end
  orders[p]=nil; send(p)
 end
end
local function find(p)
 local id=XR_AI.PlayerSquads.Get(p); if not id then return end
 if XR_AI.PlayerCommand and XR_AI.PlayerCommand.Owner(id)==p then return end
 for n,d in pairs(XR_AI.NPCs or {}) do
  if IsValid(n) and n:Health()>0 and d.fixedSquad==id and d.commandGroup==id and d.commandRole=='commander' then
   local g=XR_AI.GroupSnapshot(d)
   if g and g.task and g.task.leader==n:EntIndex() then return id,n,g.task end
  end
 end
end
local function desired(p,leader,t)
 local state=t.state
 if state=='COMBAT' then return 'COMBAT' end
 if state=='ALERT' then return 'WATCH' end
 if state=='INVESTIGATE' then
  if not t.investigator and t.target then return 'INVESTIGATE',t.target end
  return 'WATCH' -- NPC investigator retains assignment
 end
 if state=='RECOVERY' then return 'RECOVERY' end
 if state=='REGROUP' or p:GetPos():DistToSqr(leader:GetPos())>700^2 then return 'REGROUP',leader:GetPos() end
 return 'WAIT'
end
local function update(p)
 if not C.Enabled:GetBool() or not C.Groups:GetBool() or not C.SquadTasks:GetBool() then O.Clear(p,'disabled'); return end
 if XR_AI.IsPaused() then return end
 if not p:Alive() then O.Clear(p,'dead'); return end
 local id,n,t=find(p)
 if not id then O.Clear(p,'no_commander'); return end
 local now=XR_AI.Now()
 local kind,target=desired(p,n,t)
 local o=orders[p]
 if o and o.kind=='REGROUP' and o.leader==n:EntIndex() and kind=='WAIT' and (o.status=='pending' or o.status=='accepted') then kind='REGROUP' end
 -- A completed regroup can be followed by a fresh WAIT; a declined order stays declined until context changes.
 -- Stable identity for repeated task; a new commander or collective task supersedes it.
 if not o or o.group~=id or o.leader~=n:EntIndex() or (o.kind=='INVESTIGATE' and kind=='INVESTIGATE' and target and o.target and ((target.x-o.target.x)^2+(target.y-o.target.y)^2+(target.z-o.target.z)^2)>256^2) or (o.source~=t.id and o.kind~=kind) or (o.kind~=kind and (o.status=='pending' or o.status=='accepted' or (o.status=='completed' and now-(o.finished or now)>=5))) or (o.kind~=kind and kind=='REGROUP' and o.kind=='WAIT') then
  if o then O.Clear(p,'superseded') end
  serial=serial+1
  o={id=serial,group=id,leader=n:EntIndex(),source=t.id,kind=kind,status='pending',deadline=now+60}
  orders[p]=o
  if target then o.target={x=target.x,y=target.y,z=target.z} end
  emit(p,'issued'); send(p); return
 end
 o.source=t.id
 if (o.status=='pending' or o.status=='accepted') and now>=o.deadline then o.status='expired'; emit(p,'expired') end
 if o.kind=='REGROUP' and (o.status=='pending' or o.status=='accepted') then
  local v=n:GetPos(); o.target={x=v.x,y=v.y,z=v.z}
  if o.status=='accepted' and p:GetPos():DistToSqr(v)<=220^2 then o.status='completed'; o.finished=now; emit(p,'completed') end
 end
 if o.kind=='INVESTIGATE' and target and (o.status=='pending' or o.status=='accepted') then o.target={x=target.x,y=target.y,z=target.z} end
 send(p)
end
O.Update=update
function O.Respond(p,id,action)
 local o=orders[p]
 if not o or o.id~=id or not p:Alive() or XR_AI.IsPaused() or not C.Enabled:GetBool() or not C.Groups:GetBool() or not C.SquadTasks:GetBool() or XR_AI.Now()>=o.deadline then return false end
 local group,n,t=find(p)
 if group~=o.group or not n or n:EntIndex()~=o.leader then return false end
 local kind=desired(p,n,t)
 if kind~=o.kind and not (o.kind=='REGROUP' and kind=='WAIT') then return false end
 if action=='accept' and o.status=='pending' then o.status='accepted'
 elseif action=='decline' and (o.status=='pending' or o.status=='accepted') then o.status='declined'
 elseif action=='report' and o.status=='accepted' and o.kind~='REGROUP' then o.status='reported' -- not verified completion
 else return false end
 emit(p,o.status); send(p); return true
end
concommand.Add('xr_ai_player_order',function(p,_,args)
 if not IsValid(p) or not p:IsPlayer() then return end
 local now=CurTime(); if now<(limits[p] or 0) then return end; limits[p]=now+0.25
 if not O.Respond(p,tonumber(args[2]),args[1]) then p:ChatPrint('[XR AI] Приказ недоступен или устарел.') end
end)
timer.Create('XR_AI.PlayerOrders',1,0,function()
 for _,p in ipairs(player.GetAll()) do update(p) end
end)
hook.Add('PlayerDisconnected','XR_AI.OrderDisconnect',function(p) orders[p]=nil; limits[p]=nil end)
hook.Add('PlayerDeath','XR_AI.OrderDeath',function(p) O.Clear(p,'dead') end)
hook.Add('PostCleanupMap','XR_AI.OrderCleanup',function() for p in pairs(orders) do O.Clear(p,'cleanup') end end)
