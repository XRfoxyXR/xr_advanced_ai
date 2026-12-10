-- Opt-in game-only comparison, never changes health, damage or server settings.
local B={}; XR_AI.CombatBenchmark=B
local run,serial=nil,0
function B.Active() return run~=nil end
local function say(p,msg) if IsValid(p) then p:ChatPrint('[XR AI Combat] '..msg) else print('[XR AI Combat] '..msg) end end
local function allowed(p)
 return IsValid(p) and p:IsAdmin() and XR_AI.Observer.Active(p) and #player.GetAll()==1 and not XR_AI.IsPaused() and XR_AI.Config.Enabled:GetBool() and XR_AI.Config.Groups:GetBool()
end
local function cleanup(s)
 for _,e in ipairs(s.entities) do if IsValid(e) then e:Remove() end end
end
local function clean(s)
 for _,e in ipairs(s.entities) do if IsValid(e) or XR_AI.NPCs[e] then return false end end
 return true
end
local function finish(reason)
 local s=run; if not s or s.phase=='finishing' then return end
 if s.stage and s.stage.status=='RUNNING' then s.stage.status='ABORTED'; s.stage.reason=reason end
 s.phase='finishing'; timer.Remove('XR_AI.CombatStep'); cleanup(s)
 timer.Simple(.5,function()
  s.report.reason=reason; s.report.cleanup=clean(s) and 'PASS' or 'FAIL'
  file.CreateDir('xr_ai'); file.CreateDir('xr_ai/tests'); serial=serial+1
  local path='xr_ai/tests/combat_benchmark_'..os.date('%Y%m%d_%H%M%S')..'_'..serial..'.json'
  file.Write(path,util.TableToJSON(s.report,true)); run=nil; say(s.player,'Report: garrysmod/data/'..path)
 end)
end
local function track(s,e)
 if IsValid(e) and not s.tracked[e] then s.tracked[e]=true; s.entities[#s.entities+1]=e end
end
local function ground(p)
 local t=util.TraceLine({start=p+Vector(0,0,64),endpos=p-Vector(0,0,128),mask=MASK_NPCSOLID_BRUSHONLY})
 if not t.HitWorld or t.StartSolid or t.AllSolid or t.HitSky or t.HitNormal.z<.95 or math.abs(t.HitPos.z-p.z)>24 then return end
 local q=t.HitPos+Vector(0,0,2)
 local h=util.TraceHull({start=q,endpos=q+Vector(0,0,1),mins=Vector(-24,-24,0),maxs=Vector(24,24,80),mask=MASK_NPCSOLID})
 if not h.Hit and not h.StartSolid and not h.AllSolid then return q end
end
local function points(s,n,mirror)
 local out={}
 for _,side in ipairs({'Combine','Rebel'}) do
  local sign=(side=='Combine' and -1 or 1)*mirror
  for i=1,n do
   local q=ground(s.origin+Vector(sign*320,(i-(n+1)/2)*112,0))
   if not q then return nil,'insufficient flat clear floor' end
   if q:DistToSqr(s.player:GetPos())<128^2 then return nil,'player too close to test spawn' end
   out[#out+1]={pos=q,side=side,slot=i,yaw=sign<0 and 0 or 180}
  end
 end
 -- Benchmark validity check only: at least one unobstructed pair is required.
 local clear=false
 for i=1,n do
  for j=n+1,2*n do
   local tr=util.TraceLine({start=out[i].pos+Vector(0,0,48),endpos=out[j].pos+Vector(0,0,48),filter=s.player,mask=MASK_VISIBLE})
   if not tr.Hit then clear=true; break end
  end
  if clear then break end
 end
 if not clear then return nil,'no clear line between test spawns' end
 return out
end
local function counts(s)
 local result={Combine=0,Rebel=0}; local hp={Combine=0,Rebel=0}
 for e,side in pairs(s.owned) do if IsValid(e) and e:Health()>0 then result[side]=result[side]+1; hp[side]=hp[side]+e:Health() end end
 return result,hp
end
local function stats() return {emissions=0,projectiles=0,opponentDamageEvents=0,opponentBulletDamageEvents=0,reportedOpponentDamage=0,requests={},reviews={}} end
function B.Record(n,event,action,result)
 local s=run; if not s or s.phase~='fight' then return end
 local side=s.owned[n]; if not side then return end
 local st=s.stage.stats[side]; local out=event=='request' and st.requests or st.reviews
 local key=event=='request' and action or (action..':'..result); out[key]=(out[key] or 0)+1
end
local function signature()
 local values={}
 for _,k in ipairs({'enabled','control','combat','groups','difficulty','agent','agent_learning','tactical','social','squad_tasks','scale_combine','scale_rebel','custom_sight','custom_memory','custom_reaction','custom_hearing','environment','exploration','contact_reports','faction_knowledge','position_reservation','spatial_selection','move_layout','random_specialization','log','debug'}) do
  local cv=GetConVar('xr_ai_'..k); if cv then values[k]=cv:GetString() end
 end
 return values
end
local function settingsMatch(initial)
 local current=signature(); for k,v in pairs(initial) do if current[k]~=v then return false end end; return true
end
function B.Fixtures(paired)
 if not paired then return {{n=1,mirror=1},{n=1,mirror=-1},{n=5,mirror=1},{n=5,mirror=-1}} end
 return {{n=5,mirror=1,enabledSide='Combine'},{n=5,mirror=1,enabledSide='Rebel'},{n=5,mirror=-1,enabledSide='Rebel'},{n=5,mirror=-1,enabledSide='Combine'}}
end
local function step()
 local s=run; if not s or s.phase=='finishing' then return end
 if not allowed(s.player) or not settingsMatch(s.settings) then finish('runtime conditions changed'); return end
 for _,e in ipairs(ents.FindByClass('npc_*')) do if e:IsNPC() and not s.owned[e] then finish('unrelated NPC appeared'); return end end
 local now=SysTime()
 if s.phase=='next' then
  s.index=s.index+1; local fixture=s.fixtures[s.index]; if not fixture then finish('completed'); return end
  local n,mirror=fixture.n,fixture.mirror
  local pts,why=points(s,n,mirror)
  if not pts then s.report.stages[#s.report.stages+1]={size=n,mirror=mirror,enabledSide=fixture.enabledSide,status='SKIP',reason=why or 'invalid test layout'}; return end
  s.entities={}; s.owned={}; s.tracked={}; s.groups={}; s.stage={size=n,mirror=mirror,enabledSide=fixture.enabledSide,stats={Combine=stats(),Rebel=stats()},startingHP={Combine=0,Rebel=0},fixtures={},status='RUNNING'}
  s.report.stages[#s.report.stages+1]=s.stage; s.started=now; s.phase='fight'; s.deadline=now+60
  -- Spawn synchronously so both teams start on the same engine tick.
  for _,v in ipairs(pts) do
   local e=ents.Create(v.side=='Combine' and 'npc_combine_s' or 'npc_citizen'); assert(IsValid(e),'spawn failed'); track(s,e); s.owned[e]=v.side
   if v.side=='Rebel' then e:SetKeyValue('citizentype','3') end
   e:SetKeyValue('additionalequipment','weapon_smg1'); e:SetPos(v.pos); e:SetAngles(Angle(0,v.yaw,0)); e:Spawn(); e:Activate(); XR_AI.Register(e,false)
   local d=XR_AI.NPCs[e]; assert(d and d.profile.name==v.side,'registration mismatch'); local w=e:GetActiveWeapon(); track(s,w)
   assert(IsValid(w) and w:GetClass()=='weapon_smg1','weapon mismatch')
   if s.paired then
    local key=v.side..':'..v.slot; if not s.traits[key] then s.traits[key]=table.Copy(d.personality) end
    d.personality=table.Copy(s.traits[key]); d.benchmarkCombat=v.side==fixture.enabledSide
   end
   s.stage.fixtures[#s.stage.fixtures+1]={side=v.side,slot=v.slot,classID=d.classID,position={x=v.pos.x,y=v.pos.y,z=v.pos.z},personality=table.Copy(d.personality),hp=e:Health(),specialization=d.specialization,combat=d.benchmarkCombat~=false and XR_AI.Config.Combat:GetBool()}
   s.groups[v.side]=s.groups[v.side] or XR_AI.NewFixedSquadID(); XR_AI.SetFixedSquad(e,s.groups[v.side],'combat_benchmark'); s.stage.startingHP[v.side]=s.stage.startingHP[v.side]+e:Health()
  end
 elseif s.phase=='fight' then
  local alive,hp=counts(s)
  for e in pairs(s.owned) do if IsValid(e) then track(s,e:GetActiveWeapon()) end end
  local noActivity=(now-s.started>=15 and s.stage.stats.Combine.emissions+s.stage.stats.Rebel.emissions+s.stage.stats.Combine.opponentDamageEvents+s.stage.stats.Rebel.opponentDamageEvents==0 and hp.Combine==s.stage.startingHP.Combine and hp.Rebel==s.stage.startingHP.Rebel)
  if alive.Combine==0 or alive.Rebel==0 or now>=s.deadline or noActivity then
   local st=s.stage; st.survivors=alive; st.remainingHP=hp; st.duration=now-s.started; st.status='COMPLETED'
   st.outcome=alive.Combine==0 and alive.Rebel==0 and 'draw' or alive.Combine==0 and 'Rebel' or alive.Rebel==0 and 'Combine' or 'timeout'
   if noActivity and alive.Combine>0 and alive.Rebel>0 then st.status='SKIP'; st.reason='no recorded combat activity in 15 seconds'; st.outcome='no_activity' end
   cleanup(s); s.phase='cleanup'; s.deadline=now+3
  end
 elseif s.phase=='cleanup' then
  if clean(s) then s.stage.cleanup='PASS'; s.phase='next' elseif now>s.deadline then s.stage.cleanup='FAIL'; finish('cleanup timeout') end
 end
end
hook.Add('EntityFireBullets','XR_AI.CombatBenchmarkShots',function(e,b)
 local s=run; if not s or s.phase~='fight' or not IsValid(e) then return end
 if e:IsWeapon() then e=e:GetOwner() end
 local side=s.owned[e]; if not side then return end
 local m=s.stage.stats[side]; m.emissions=m.emissions+1; m.projectiles=m.projectiles+(b.Num or 1)
end)
hook.Add('PostEntityTakeDamage','XR_AI.CombatBenchmarkDamage',function(e,dmg,took)
 local s=run; if not s or s.phase~='fight' or not took then return end
 local a=s.owned[dmg:GetAttacker()]; local b=s.owned[e]; if not a or not b or a==b then return end
 local m=s.stage.stats[a]; m.opponentDamageEvents=m.opponentDamageEvents+1; m.reportedOpponentDamage=m.reportedOpponentDamage+dmg:GetDamage(); if dmg:IsBulletDamage() then m.opponentBulletDamageEvents=m.opponentBulletDamageEvents+1 end
end)
hook.Add('CreateEntityRagdoll','XR_AI.CombatBenchmarkRagdolls',function(e,r) if run and run.owned[e] then track(run,r) end end)
concommand.Add('xr_ai_test_combat',function(p,_,args)
 if not IsValid(p) or not p:IsAdmin() then return end
 if args[1]=='stop' then if run and run.player==p then finish('cancelled') end; return end
 if run or XR_AI.Scenarios.Active() or XR_AI.StressTests.Active() then say(p,'Another test is active.'); return end
 if not allowed(p) or #ents.FindByClass('npc_*')>0 then say(p,'Use an empty map, one observer admin, enabled AI and groups, no pause.'); return end
 local tr=p:GetEyeTrace(); if not tr.HitWorld then say(p,'Aim at a spacious flat floor.'); return end
 local control=XR_AI.Config.Control:GetBool(); local paired=args[1]=='paired'
 if paired and (not control or not XR_AI.Config.Combat:GetBool() or XR_AI.Difficulty:GetInt()<3) then say(p,'Paired test requires XR control, combat enabled and difficulty >= 3.'); return end
 local config=signature()
 run={player=p,origin=tr.HitPos,control=control,paired=paired,fixtures=B.Fixtures(paired),traits={},settings=config,index=0,phase='next',entities={},owned={},tracked={},report={version=XR_AI.Version,map=game.GetMap(),suite='combat_benchmark',mode=paired and 'paired' or 'legacy',control=control,settings=config,weapon='weapon_smg1',stages={},measurement=paired and 'matched traits and spawns; one faction uses XR combat, swapped on each paired layout; other XR features remain active; engine randomness not controlled' or 'same weapon, mirrored positions, native health; current XR settings, not exact projectile accuracy'}}
 timer.Create('XR_AI.CombatStep',.2,0,function() local ok,err=xpcall(step,debug.traceback); if not ok and run then run.report.error=err; finish('error') end end)
 say(p,'Started. Do not interact with fixtures. Use xr_ai_test_combat stop to cancel.')
end)
hook.Add('PreCleanupMap','XR_AI.CombatBenchmarkCleanup',function() if run then finish('map cleanup') end end)
hook.Add('PlayerDisconnected','XR_AI.CombatBenchmarkDisconnect',function(p) if run and run.player==p then finish('disconnect') end end)
