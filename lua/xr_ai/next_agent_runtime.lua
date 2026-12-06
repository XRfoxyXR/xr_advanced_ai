-- Separate registry: never pass NextBots to legacy NPC-only APIs.
local R={Class='xr_ai_agent',Limit=16,Agents=setmetatable({},{__mode='k'})}; XR_AI.NextAgents=R
R.Core=include('xr_ai/next_agent_core.lua')
local selected=setmetatable({},{__mode='k'}); local limits=setmetatable({},{__mode='k'})
function R.Testing()
 for _,name in ipairs({'Scenarios','StressTests','CombatBenchmark'}) do local t=XR_AI[name]; if t and t.Active and t.Active() then return true end end
 return false
end
function R.Allowed(p) return IsValid(p) and p:IsPlayer() and p:IsAdmin() and p:Alive() end
function R.Count() local n=0; for e in pairs(R.Agents) do if IsValid(e) then n=n+1 end end; return n end
function R.Emit(e,event,detail) if XR_AI.TelemetryNextAgent then XR_AI.TelemetryNextAgent(e,event,detail) end end
function R.Snapshot(e)
 local s=e.XRState; if not s then return nil end
 local p=e:GetPos(); local t=s.task; local goal=t and t.pos
 local count=0; for _ in pairs(s.memory) do count=count+1 end
 return {id=e:EntIndex(),phase=s.phase,mode=e.XRMode,curiosity=s.curiosity,completed=s.completed,failed=s.failed,cancelled=s.cancelled,position={x=p.x,y=p.y,z=p.z},goal=goal and {x=goal.x,y=goal.y,z=goal.z},memory=count,experience=s.brain.experience,historyCount=#s.brain.history,last=s.last,observations=e.XRObservations or 0,animation={model=e:GetModel(),sequence=e:GetSequence(),name=e:GetSequenceName(e:GetSequence()),mode=e.XRAnimMode,source=e.XRAnimSource,cycle=e:GetCycle(),playbackRate=e:GetPlaybackRate(),speed=e.XRAnimSpeed,groundSpeed=e.XRAnimGroundSpeed,grounded=e.XRAnimGrounded,moveX=e.XRAnimMoveX,moveY=e.XRAnimMoveY,updates=e.XRAnimUpdates}}
end
function R.Spawn(p,tr,model)
 if not R.Allowed(p) or R.Testing() or R.Count()>=R.Limit or not tr.Hit or tr.HitSky or tr.HitNormal.z<.7 or tr.HitPos:DistToSqr(p:GetPos())>8000^2 then return nil end
 local pos=tr.HitPos+Vector(0,0,3)
 if not util.IsInWorld(pos) then return nil end
 local hull=util.TraceHull({start=pos,endpos=pos,mins=Vector(-16,-16,0),maxs=Vector(16,16,72),mask=MASK_NPCSOLID})
 if hull.Hit or hull.StartSolid then return nil end
 local e=ents.Create(R.Class); if not IsValid(e) then return nil end
 e.XRModel=model=='rebel' and 'models/Humans/Group03/male_07.mdl' or 'models/player/combine_soldier.mdl'
 e:SetPos(pos); e:Spawn(); if not IsValid(e) then return nil end; e:Activate(); if not IsValid(e) then return nil end
 selected[p]=e; return e
end
local function validSelected(p)
 local e=selected[p]; if not IsValid(e) or not R.Agents[e] then return nil end; return e
end
-- TextMsg has a 255-byte total message limit, including protocol overhead.
-- Split pretty JSON into short lines; never cut a UTF-8 continuation byte.
function R.PrintInspect(p,snap)
 local encoded=util.TableToJSON(snap,true)
 if type(encoded)~='string' or encoded=='' then return false end
 p:PrintMessage(HUD_PRINTCONSOLE,'[XR Agent] Inspect #'..tostring(snap.id))
 for line in (encoded..'\n'):gmatch('([^\n]*)\n') do
  local i=1
  while i<=#line do
   local last=math.min(i+199,#line)
   while last<#line do
    local b=line:byte(last+1)
    if b<128 or b>=192 then break end
    last=last-1
   end
   p:PrintMessage(HUD_PRINTCONSOLE,line:sub(i,last))
   i=last+1
  end
 end
 return true
end
local function say(p,t) p:ChatPrint('[XR Agent] '..t) end
concommand.Add('xr_ai_nextagent',function(p,_,args)
 if not R.Allowed(p) or R.Testing() then return end
 local now=CurTime(); if now<(limits[p] or 0) then return end; limits[p]=now+.25
 local op=args[1] or 'help'
 if op=='spawn' then
  local e=R.Spawn(p,p:GetEyeTrace(),args[2]); if not IsValid(e) then say(p,'Не удалось создать агента: проверь поверхность, место и лимит 16.'); return end
  undo.Create('XR Agent'); undo.AddEntity(e); undo.SetPlayer(p); undo.Finish(); p:AddCleanup('sents',e)
  say(p,'Создан и выбран агент #'..e:EntIndex()); return
 elseif op=='select' then
  local e=p:GetEyeTrace().Entity; if R.Agents[e] and IsValid(e) then selected[p]=e; say(p,'Выбран #'..e:EntIndex()) else say(p,'Наведи прицел на XR Agent.') end; return
 elseif op=='help' then say(p,'spawn [combine/rebel], select, move, hold, auto, inspect, remove, nav'); return
 elseif op=='nav' then say(p,'Navmesh: '..navmesh.GetNavAreaCount()..' областей'); return end
 local e=validSelected(p); if not e then say(p,'Сначала выбери агента (select).'); return end
 if op=='move' then
  local tr=p:GetEyeTrace(); if not tr.HitWorld or tr.HitSky or tr.HitNormal.z<.7 or tr.HitPos:DistToSqr(p:GetPos())>8000^2 then say(p,'Наведи прицел на поверхность карты.'); return end
  local area=navmesh.GetNearestNavArea(tr.HitPos,false,120,true,true)
  if not IsValid(area) then say(p,'Нет navmesh рядом с точкой.'); return end
  local pos=area:GetClosestPointOnArea(tr.HitPos)
  if pos:DistToSqr(tr.HitPos)>120^2 then say(p,'Точка вне navmesh.'); return end
  e:XRSetOrder('MOVE',pos); say(p,'Назначена точка перемещения.')
 elseif op=='auto' or op=='hold' then e:XRSetOrder(op=='auto' and 'AUTO' or 'HOLD'); say(p,op)
 elseif op=='inspect' then local snap=R.Snapshot(e); if snap and R.PrintInspect(p,snap) then say(p,'Состояние выведено в консоль.') else say(p,'Не удалось получить состояние агента.') end
 elseif op=='remove' then e:Remove(); selected[p]=nil end
end)
hook.Add('PlayerDisconnected','XR_AI.NextAgentCleanup',function(p) selected[p]=nil; limits[p]=nil end)
