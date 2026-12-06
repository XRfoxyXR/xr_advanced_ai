-- Optional game scenario. Server owns rules; admin observers edit only.
local M=include('xr_ai/sandbox_core.lua'); local S={}; XR_AI.Sandbox=S
local points,score,limits={}, {Combine=0,Resistance=0},{}
local running,serial=false,0
util.AddNetworkString('XR_AI_SandboxState')
local function allowed(p) return IsValid(p) and p:IsPlayer() and p:IsAdmin() and p:Alive() and XR_AI.Observer.Active(p) and XR_AI.PlayerFactions.Get(p)=='observer' end
local function testing()
 for _,k in ipairs({'Scenarios','StressTests','CombatBenchmark'}) do local t=XR_AI[k]; if t and t.Active and t.Active() then return true end end
 return false
end
local function emit(kind,d) if XR_AI.TelemetrySandbox then XR_AI.TelemetrySandbox(kind,d) end end
function S.Active() return running end
function S.Goal(g)
 if not running or testing() or not XR_AI.Config.Enabled:GetBool() or not XR_AI.Config.Control:GetBool() then return nil end
 return M.Choose(points,g.summary.faction)
end
local function snapshot()
 local rows={}
 for _,p in pairs(points) do rows[#rows+1]={id=p.id,kind=p.kind,name=p.name,owner=p.owner,claim=p.claim,progress=p.progress,radius=p.radius,pos={x=p.pos.x,y=p.pos.y,z=p.pos.z},a=p.a,b=p.b} end
 table.sort(rows,function(a,b) return a.id<b.id end)
 return rows
end
local function send(p)
 if not allowed(p) then return end
 net.Start('XR_AI_SandboxState'); net.WriteBool(running); net.WriteTable(score); net.WriteTable(snapshot()); net.Send(p)
end
local function create(p,kind,side,radius,name)
 if running or testing() or table.Count(points)>=32 then return false end
 if kind~='base' and kind~='flag' then return false end
 if kind=='base' and not M.Side(side) then return false end
 if kind=='flag' then side='neutral' end
 radius=tonumber(radius) or 256; if radius~=radius then return false end
 local tr=p:GetEyeTrace()
 if not tr.Hit or tr.HitSky or not tr.HitWorld or tr.HitNormal.z<0.7 or tr.HitPos:DistToSqr(p:GetPos())>8000^2 or not util.IsInWorld(tr.HitPos) then return false end
 radius=math.Clamp(radius,192,512)
 for _,o in pairs(points) do if o.pos:DistToSqr(tr.HitPos)<(o.radius+radius)^2 then return false end end
 name=tostring(name or ''):sub(1,48):gsub('[%c]',''); serial=serial+1
 if name=='' then name=kind..' '..serial end
 points[serial]={id=serial,kind=kind,owner=side,name=name,pos=tr.HitPos+Vector(0,0,2),radius=radius,progress=0}
 emit('created',{id=serial,kind=kind,owner=side,name=name}); return true
end
function S.Tick()
 if not running or testing() or XR_AI.IsPaused() or not XR_AI.Config.Enabled:GetBool() or not XR_AI.Config.Control:GetBool() then return end
 for _,p in pairs(points) do
  if p.kind=='flag' then
   local a,b=0,0
   for n,d in pairs(XR_AI.NPCs or {}) do
    if IsValid(n) and n:Health()>0 and n:GetPos():DistToSqr(p.pos)<=p.radius^2 and math.abs(n:GetPos().z-p.pos.z)<=72 then
     local side=d.profile and d.profile.name
     if side=='Combine' or side=='Metropolice' then a=a+1 elseif side=='Rebel' then b=b+1 end
    end
   end
   p.a,p.b=a,b
   if M.Step(p,a,b,1) then emit('captured',{id=p.id,owner=p.owner}) end
   if M.Side(p.owner) then score[p.owner]=score[p.owner]+1 end
  end
 end
end
concommand.Add('xr_ai_sandbox',function(p,_,args)
 if not allowed(p) then return end
 local now=CurTime(); if now<(limits[p] or 0) then return end; limits[p]=now+0.25
 local op=args[1]; local ok=false
 if op=='create' then ok=create(p,args[2],args[3],args[4],table.concat(args,' ',5))
 elseif op=='delete' and not running then local id=tonumber(args[2]); if id and points[id] then points[id]=nil; ok=true end
 elseif op=='start' and not testing() then for _,pt in pairs(points) do if pt.kind=='flag' then running=true; ok=true; break end end
 elseif op=='stop' then running=false; for _,pt in pairs(points) do pt.claim=nil; pt.progress=0 end; ok=true
 elseif op=='reset' and not running then score={Combine=0,Resistance=0}; for _,pt in pairs(points) do if pt.kind=='flag' then pt.owner='neutral'; pt.progress=0; pt.claim=nil end end; ok=true
 elseif op=='list' then send(p); return end
 p:ChatPrint('[XR AI Sandbox] '..(ok and 'OK: ' or 'Недоступно: ')..tostring(op)); if ok then emit(op,{running=running}) end; send(p)
end)
timer.Create('XR_AI.Sandbox',1,0,function() S.Tick(); for _,p in ipairs(player.GetAll()) do send(p) end end)
hook.Add('PlayerDisconnected','XR_AI.SandboxLimits',function(p) limits[p]=nil end)
hook.Add('PostCleanupMap','XR_AI.SandboxCleanup',function() points={}; running=false; score={Combine=0,Resistance=0} end)
