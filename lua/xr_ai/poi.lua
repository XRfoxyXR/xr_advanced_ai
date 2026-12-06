-- Shared world objectives, server authoritative; only active admin observers may edit.
local P={}
XR_AI.POI=P
local points,jobs,limits={},{},{}
local serial=0
util.AddNetworkString('XR_AI_POIList')
local function allowed(p) return IsValid(p) and p:IsPlayer() and p:Alive() and p:IsAdmin() and XR_AI.Observer.Active(p) and XR_AI.PlayerFactions.Get(p)=='observer' end
local function vec(v) return {x=v.x,y=v.y,z=v.z} end
local function emit(event,d) if XR_AI.TelemetryPOI then XR_AI.TelemetryPOI(event,d) end end
local function finish(id,reason)
 local j=jobs[id]; if not j then return end
 jobs[id]=nil; emit('ended',{group=id,point=j.point,kind=j.kind,reason=reason,status=j.status})
end
local function current(id,j)
 local i,p=XR_AI.Observer.Intent(id)
 return p==j.owner and i==j.intent
end
function P.Create(p,name,radius,pos)
 if not allowed(p) or not pos or not util.IsInWorld(pos) then return nil end
 name=tostring(name or ''):sub(1,48):gsub('[%c]',''):match('^%s*(.-)%s*$')
 if name=='' then return nil end
 local count=0; for _ in pairs(points) do count=count+1 end
 if count>=64 then return nil end
 radius=tonumber(radius) or 256; if radius~=radius then return nil end
 serial=serial+1; local id=tostring(serial)
 points[id]={id=id,name=name,radius=math.Clamp(radius,96,1024),pos=Vector(pos.x,pos.y,pos.z)}
 emit('created',{point=id,name=name,radius=points[id].radius,pos=vec(pos)}); return id
end
function P.Delete(p,id)
 if not allowed(p) or not points[id] then return false end
 for group,j in pairs(jobs) do if j.point==id then
  if current(group,j) then XR_AI.Observer.Release(j.owner,group,'poi_deleted') end
  finish(group,'point_deleted')
 end end
 points[id]=nil; emit('deleted',{point=id}); return true
end
function P.Assign(p,group,id,kind,pace)
 if not allowed(p) or not points[id] or (kind~='regroup' and kind~='investigate' and kind~='move' and kind~='secure') then return false,'Недоступная точка или задача.' end
 local ok,msg=XR_AI.Observer.Set(p,group,kind,points[id].pos,pace)
 if not ok then return false,msg end
 finish(group,'replaced')
 local intent=XR_AI.Observer.Intent(group)
 intent.radius=points[id].radius
 jobs[group]={owner=p,point=id,kind=kind,intent=intent,status='active',inside=0,total=0}
 emit('assigned',{group=group,point=id,kind=kind,pace=intent.pace,slot=p:EntIndex()}); return true,msg
end
function P.Update()
 for group,j in pairs(jobs) do
  local pt=points[j.point]
  if not pt or not current(group,j) then finish(group,'authority_or_intent_changed')
  else
   local total,inside,scoutInside=0,0,false
   for n,d in pairs(XR_AI.NPCs) do
    if IsValid(n) and n:Health()>0 and d.groupId==group then
     total=total+1
     if n:GetPos():DistToSqr(pt.pos)<=pt.radius^2 then
      inside=inside+1
      if d.squadOrder and d.squadOrder.duty=='INVESTIGATE' then scoutInside=true end
     end
    end
   end
   local status=j.status
   if status~='reached' and total>0 and (((j.kind=='regroup' or j.kind=='move' or j.kind=='secure') and inside==total) or (j.kind=='investigate' and scoutInside)) then j.status='reached' end
   if inside~=j.inside or total~=j.total or status~=j.status then
    j.inside,j.total=inside,total
    emit('progress',{group=group,point=j.point,kind=j.kind,inside=inside,total=total,status=j.status})
   end
  end
 end
end
local function send(p)
 if not allowed(p) then return end
 local rows,orders={},{}
 for _,pt in pairs(points) do rows[#rows+1]={id=pt.id,name=pt.name,radius=pt.radius,pos=vec(pt.pos)} end
 for group,j in pairs(jobs) do orders[#orders+1]={group=group,point=j.point,kind=j.kind,status=j.status,inside=j.inside,total=j.total} end
 table.sort(rows,function(a,b) return tonumber(a.id)<tonumber(b.id) end)
 while #orders>128 do table.remove(orders) end
 net.Start('XR_AI_POIList'); net.WriteTable(rows); net.WriteTable(orders); net.Send(p)
end
concommand.Add('xr_ai_poi',function(p,_,args)
 if not allowed(p) then return end
 local now=CurTime(); if now<(limits[p] or 0) then return end; limits[p]=now+0.25
 local op=args[1]; local msg='Операция недоступна.'
 if op=='create' then
  local tr=p:GetEyeTrace()
  if tr.Hit and not tr.HitSky and tr.HitPos:DistToSqr(p:GetPos())<=8000^2 then
   local id=P.Create(p,table.concat(args,' ',3),args[2],tr.HitPos); if id then msg='Создана точка '..id end
  end
 elseif op=='delete' then if P.Delete(p,args[2]) then msg='Точка удалена.' end
 elseif op=='assign' then local ok; ok,msg=P.Assign(p,args[2],args[3],args[4])
 elseif op=='list' then send(p); return end
 p:ChatPrint('[XR AI] '..msg); send(p)
end)
timer.Create('XR_AI.POI',1,0,function()
 if not XR_AI.IsPaused() then P.Update() end
 for _,p in ipairs(player.GetAll()) do send(p) end
end)
hook.Add('PlayerDisconnected','XR_AI.POILimits',function(p) limits[p]=nil end)
hook.Add('PostCleanupMap','XR_AI.POICleanup',function() for id in pairs(jobs) do finish(id,'cleanup') end; points={} end)
