AddCSLuaFile('shared.lua'); AddCSLuaFile('cl_init.lua'); include('shared.lua')
local function R() return XR_AI.NextAgents end
local function core() return XR_AI.Agent end
local function now() return XR_AI.Now() end
local function active() return XR_AI.Config.Enabled:GetBool() and XR_AI.Config.Control:GetBool() and XR_AI.Config.Agent:GetBool() and not XR_AI.IsPaused() and not R().Testing() end
local function emit(e,name,detail) R().Emit(e,name,detail) end
function ENT:SpawnFunction(p,tr) return R().Spawn(p,tr,'combine') end
function ENT:Initialize()
 if not XR_AI or not XR_AI.NextAgents or R().Count()>=R().Limit then self:Remove(); return end
 self:SetModel(self.XRModel or 'models/player/combine_soldier.mdl')
 self.XRPlayerAnimation=self:GetModel():lower()=='models/player/combine_soldier.mdl'
 self:SetHealth(50); self:SetMaxHealth(50); self:SetCollisionBounds(Vector(-16,-16,0),Vector(16,16,72))
 self.loco:SetDesiredSpeed(0); self.loco:SetAcceleration(350); self.loco:SetDeceleration(500)
 self.XRState=R().Core.New(core().New(),math.Rand(.3,.9)); self.XRMode='AUTO'; self.XRObservations=0
 self.XRSerial=0; self.XRNextScan=0; self.XRPhase='IDLE'; R().Agents[self]=true
 emit(self,'spawn',R().Snapshot(self)); self:XRActivity(ACT_IDLE)
end
function ENT:XRActivity(a)
 if not self.XRPlayerAnimation then
  if self.XRActivityID~=a then self.XRActivityID=a; self:StartActivity(a) end
  return
 end
 -- BodyUpdate applies the sequence after the model has been initialized.
 self.XRActivityID=a
end
local function validSequence(ent,id)
 if type(id)~='number' or id<0 then return false end
 local name=string.lower(ent:GetSequenceName(id) or '')
 return name~='' and name~='reference' and name~='ragdoll' and name~='ref' and ent:SequenceDuration(id)>0
end
-- Player models use nine-way locomotion blends. A valid sequence alone
-- is insufficient: at move_x=move_y=0 walk_all blends to idle.
local animationActivities={
 idle={'ACT_HL2MP_IDLE','ACT_HL2MP_IDLE_PASSIVE','ACT_HL2MP_IDLE_SMG1','ACT_IDLE'},
 walk={'ACT_HL2MP_WALK','ACT_HL2MP_WALK_PASSIVE','ACT_HL2MP_WALK_SMG1','ACT_WALK'},
 air={'ACT_HL2MP_JUMP','ACT_HL2MP_JUMP_PASSIVE','ACT_HL2MP_JUMP_SMG1','ACT_JUMP'}
}
local animationNames={
 idle={'idle_all_01','idle_all_02','idle','idle_smg1'},
 walk={'walk_all','walk_all_moderate','walk','walk_smg1'},
 air={'jump_holding_jump','jump_passive','jump_smg1','jump'}
}
function ENT:XRResolveSequence(mode)
 for _,name in ipairs(animationActivities[mode]) do
  local act=_G[name]
  if type(act)=='number' then local id=self:SelectWeightedSequence(act); if validSequence(self,id) then return id,name end end
 end
 for _,name in ipairs(animationNames[mode]) do local id=self:LookupSequence(name); if validSequence(self,id) then return id,name end end
 return nil,'missing'
end
local function setPose(ent,name,value)
 local id=ent:LookupPoseParameter(name)
 if type(id)~='number' or id<0 then return false end
 ent:SetPoseParameter(name,value); return true
end
function ENT:BodyUpdate()
 if not self.XRPlayerAnimation then
  -- Preserve the base NextBot behaviour for the already working rebel model.
  self.BaseClass.BodyUpdate(self); return
 end
 local velocity=self.loco:GetVelocity()
 local speed=velocity:Length2D()
 local grounded=self.loco:IsOnGround()
 local mode=not grounded and 'air' or (speed>5 and 'walk' or 'idle')
 self.XRAnimCache=self.XRAnimCache or {}
 self.XRAnimRetry=self.XRAnimRetry or {}
 local cached=self.XRAnimCache[mode]
 if not cached and CurTime()>=(self.XRAnimRetry[mode] or 0) then
  local id,source=self:XRResolveSequence(mode)
  if id then cached={id=id,source=source}; self.XRAnimCache[mode]=cached
  else self.XRAnimRetry[mode]=CurTime()+1 end
 end
 -- If there is no jump sequence, retain a supported ground animation.
 if not cached and mode=='air' then
  mode=speed>5 and 'walk' or 'idle'; cached=self.XRAnimCache[mode]
 end
 if cached and (self.XRAnimMode~=mode or self:GetSequence()~=cached.id) then
  self.XRAnimMode=mode; self.XRAnimSequence=cached.id; self.XRAnimSource=cached.source
  self:ResetSequence(cached.id); self:ResetSequenceInfo(); self:SetCycle(0)
 end
 local x,y=0,0
 if mode=='walk' and speed>5 then
  -- Use full directional weight before querying ground speed. Do not rely
  -- on BodyMoveXY's ground-speed calculation with a zeroed idle blend.
  x=math.Clamp(velocity:Dot(self:GetForward())/speed,-1,1)
  y=math.Clamp(-velocity:Dot(self:GetRight())/speed,-1,1)
 end
 local px=setPose(self,'move_x',x); local py=setPose(self,'move_y',y)
 if px or py then self:InvalidateBoneCache() end
 local rate=1
 local groundSpeed=0
 if self.XRAnimMode=='walk' and self.XRAnimSequence then
  groundSpeed=self:GetSequenceGroundSpeed(self.XRAnimSequence) or 0
  rate=math.Clamp(speed/(groundSpeed>1 and groundSpeed or 120),.35,2.5)
 end
 self:SetPlaybackRate(rate)
 -- Exactly one frame advance; BodyMoveXY is deliberately not called.
 self:FrameAdvance()
 self.XRAnimSpeed=speed; self.XRAnimGroundSpeed=groundSpeed; self.XRAnimGrounded=grounded
 self.XRAnimMoveX=px and x or nil; self.XRAnimMoveY=py and y or nil
 self.XRAnimUpdates=(self.XRAnimUpdates or 0)+1
end
function ENT:XRFinish(result,reason)
 local s=self.XRState; if not s or not s.task then return end
 local t=s.task; R().Core.Finish(s,core(),result,now(),XR_AI.Config.AgentLearning:GetBool())
 self.XRPath=nil; self.loco:SetDesiredSpeed(0); self:XRActivity(ACT_IDLE)
 emit(self,'outcome',{kind=t.kind,key=t.key,result=result,reason=reason,state=R().Snapshot(self)})
end
function ENT:XRSetOrder(mode,pos)
 if not self.XRState then return end
 self:XRFinish('CANCELLED','new_order'); self.XRSerial=self.XRSerial+1; self.XRMode=mode; self.XRRequested=pos; self.XRState.next=now(); self.XRState.phase=mode=='HOLD' and 'HOLD' or 'IDLE'
 emit(self,'order',{mode=mode})
end
-- The planner only receives nearby areas whose sample is directly visible.
function ENT:XRObserve()
 local rows={}; local origin=self:GetPos(); local eye=origin+Vector(0,0,58)
 local areas=navmesh.Find(origin,550,48,72); local checked=0
 for _,a in ipairs(areas) do
  if checked>=24 then break end
  if IsValid(a) then
   checked=checked+1; local pos=a:GetCenter(); local dist=origin:Distance(pos)
   if dist>=100 and dist<=550 and math.abs(pos.z-origin.z)<=72 then
    local tr=util.TraceLine({start=eye,endpos=pos+Vector(0,0,36),filter=self,mask=MASK_VISIBLE})
    if not tr.Hit then rows[#rows+1]={key=tostring(a:GetID()),pos=pos,distance=dist,visible=true} end
   end
  end
 end
 self.XRObservations=self.XRObservations+#rows; return rows
end
function ENT:XRBegin(kind,key,pos)
 local s=self.XRState; R().Core.Start(s,core(),kind,key,pos,now())
 local path=Path('Follow'); path:SetMinLookAheadDistance(100); path:SetGoalTolerance(32)
 local ok=path:Compute(self,pos)
 if not ok or not path:IsValid() then self:XRFinish('FAILED','no_path'); return end
 self.XRPath=path; self.XRProgressPos=self:GetPos(); self.XRProgressTime=now(); self.XRNextObserve=0
 emit(self,'plan',R().Snapshot(self))
end
function ENT:XRStep()
 local s=self.XRState; if not s then return end
 if not active() then
  if not XR_AI.IsPaused() and s.task then self:XRFinish('CANCELLED','control_suspended') end
  self.loco:SetDesiredSpeed(0); self:XRActivity(ACT_IDLE); return
 end
 local t=s.task; local stamp=now()
 if t and t.kind=='AUTO' and not XR_AI.Config.Exploration:GetBool() then self:XRFinish('CANCELLED','exploration_disabled'); return end
 if t then
  if stamp>=t.deadline then self:XRFinish('FAILED','deadline'); return end
  if t.phase=='TRAVEL' then
   if self:GetPos():DistToSqr(t.pos)<=40^2 then
    self.XRPath=nil; self.loco:SetDesiredSpeed(0); self:XRActivity(ACT_IDLE)
    if t.kind=='MOVE' then self:XRFinish('DONE','arrived'); self.XRMode='HOLD'; return end
    R().Core.Arrive(s,stamp); self.XRObservedAtArrival=self.XRObservations; self.XRNextObserve=stamp; emit(self,'observe',R().Snapshot(self)); return
   end
   if not self.XRPath or not self.XRPath:IsValid() then self:XRFinish('FAILED','path_ended'); return end
   if self.loco:IsStuck() then self.loco:ClearStuck(); self:XRFinish('FAILED','stuck'); return end
   if self:GetPos():DistToSqr(self.XRProgressPos)>=20^2 then self.XRProgressPos=self:GetPos(); self.XRProgressTime=stamp elseif stamp-self.XRProgressTime>4 then self:XRFinish('FAILED','no_progress'); return end
   self.loco:SetDesiredSpeed(105+s.curiosity*35); self:XRActivity(ACT_WALK); self.XRPath:Update(self)
  elseif t.phase=='OBSERVE' then
   if self:GetPos():DistToSqr(t.pos)>80^2 then self:XRFinish('FAILED','left_area'); return end
   if stamp>=self.XRNextObserve then self.XRNextObserve=stamp+.6; self:XRObserve() end
   if stamp>=t.untilTime and self.XRObservations>self.XRObservedAtArrival then self:XRFinish('DONE','observed') end
  end
  return
 end
 if self.XRMode=='HOLD' then s.phase='HOLD'; return end
 if stamp<s.next then return end
 if navmesh.GetNavAreaCount()==0 then s.phase='NO_NAV'; s.next=stamp+3; return end
 if self.XRMode=='MOVE' and self.XRRequested then local p=self.XRRequested; self.XRRequested=nil; self:XRBegin('MOVE','manual:'..self.XRSerial,p); if not s.task then self.XRMode='HOLD' end; return end
 if self.XRMode=='MOVE' then self.XRMode='HOLD'; s.phase='HOLD'; return end
 if not XR_AI.Config.Exploration:GetBool() then s.phase='IDLE'; s.next=stamp+1; return end
 local rows=self:XRObserve(); local best=R().Core.Select(s,rows,stamp)
 if best then self:XRBegin('AUTO',best.key,best.pos) else s.phase='NO_TARGET'; s.next=stamp+2+s.curiosity end
end
function ENT:RunBehaviour()
 while true do self:XRStep(); coroutine.yield() end
end
function ENT:OnInjured(dmg) if self:Health()<=0 then self:Remove() end end
function ENT:OnKilled(dmg) self:Remove() end
function ENT:OnRemove()
 if XR_AI and XR_AI.NextAgents then R().Agents[self]=nil end
end
