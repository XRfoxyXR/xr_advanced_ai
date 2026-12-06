-- Server validates commands independently of the client RTS interface.
util.AddNetworkString('XR_AI_RTSCommand')
util.AddNetworkString('XR_AI_RTSError')
local errorLimits={}
local limits={}
local function allowed(p)
 return IsValid(p) and p:IsPlayer() and p:Alive() and p:IsAdmin() and XR_AI.Observer.Active(p) and XR_AI.PlayerFactions.Get(p)=='observer'
end
local function finite(x) return x==x and math.abs(x)<100000 end
net.Receive('XR_AI_RTSCommand',function(len,p)
 if len>2048 or not allowed(p) then return end
 local now=CurTime(); if now<(limits[p] or 0) then return end; limits[p]=now+0.25
 local id=net.ReadString(); local kind=net.ReadString(); local point=net.ReadString(); local dir=net.ReadVector(); local pace=net.ReadString()
 if pace~='auto' and pace~='walk' and pace~='run' then return end
 if #id==0 or #id>64 or #point>16 then return end
 if kind~='move' and kind~='regroup' and kind~='investigate' and kind~='hold' and kind~='auto' and kind~='secure' and kind~='hold_here' then return end
 local ok,msg
 if point~='' then
  if kind~='move' and kind~='regroup' and kind~='investigate' and kind~='secure' then return end
  ok,msg=XR_AI.POI.Assign(p,id,point,kind,pace)
 else
  local pos
  if kind~='hold' and kind~='auto' and kind~='hold_here' then
   if not finite(dir.x) or not finite(dir.y) or not finite(dir.z) or dir:LengthSqr()<0.8 or dir:LengthSqr()>1.2 then return end
   dir=dir:GetNormalized()
   if dir:Dot(p:EyeAngles():Forward())<0.15 then return end
   local start=p:EyePos()
   local tr=util.TraceLine({start=start,endpos=start+dir*8000,filter=p,mask=MASK_NPCSOLID_BRUSHONLY})
   if not tr.Hit or tr.HitSky or tr.StartSolid or tr.AllSolid or not util.IsInWorld(tr.HitPos) then p:ChatPrint('[XR AI] Недоступная точка.'); return end
   pos=tr.HitPos
  end
  ok,msg=XR_AI.Observer.Set(p,id,kind,pos,pace)
 end
 p:ChatPrint('[XR AI] '..tostring(msg))
end)
hook.Add('PlayerDisconnected','XR_AI.RTSLimits',function(p) limits[p]=nil; errorLimits[p]=nil end)
net.Receive('XR_AI_RTSError',function(len,p)
 if len>6200 or not allowed(p) then return end
 local now=RealTime(); if now<(errorLimits[p] or 0) then return end; errorLimits[p]=now+10
 local msg=net.ReadString():sub(1,768)
 if XR_AI.TelemetryLuaError then XR_AI.TelemetryLuaError(msg,'client_reported',nil,'XR Advanced AI RTS') end
end)
