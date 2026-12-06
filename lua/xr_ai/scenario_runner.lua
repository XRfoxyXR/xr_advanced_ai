-- Opt-in live integration suite, one administrator on an empty test map only.
local S={}; XR_AI.Scenarios=S
local run
function S.Active() return run~=nil end
local expected={"registration","leadership_initial","reservation_live","leadership_succession","valid_goal_preserved","memory_alternative_live_geometry","memory_revalidation","natural_memory_selection","engine_movement"}
local function say(p,msg) if IsValid(p) then p:ChatPrint('[XR AI Scenario] '..msg) else print('[XR AI Scenario] '..msg) end end
local function result(name,status,detail)
    local r=run.report; r.tests[#r.tests+1]={name=name,status=status,detail=detail}; r.summary[status]=r.summary[status]+1
end
local function finish(reason)
    if not run or run.phase=='finishing' then return end
    local s=run; timer.Remove('XR_AI.ScenarioStep')
    if s.full then s.report.standard=XR_AI.Tests.Collect("all") end
    if s.group then XR_AI.Observer.Release(s.player,s.group,'scenario_cleanup') end
    local done={}; for _,r in ipairs(s.report.tests) do done[r.name]=true end
    for _,name in ipairs(expected) do if not done[name] then result(name,'SKIP','not reached: '..reason) end end
    for _,e in ipairs(s.entities) do if IsValid(e) then e:Remove() end end
    s.report.reason=reason
    -- Keep runner busy until actual removal is verified.
    s.phase='finishing'; timer.Simple(0.5,function()
    local clean=true; for _,e in ipairs(s.entities) do if IsValid(e) or XR_AI.NPCs[e] then clean=false end end
    result('cleanup',clean and 'PASS' or 'FAIL','actual removal and registry check')
    file.CreateDir('xr_ai'); file.CreateDir('xr_ai/tests')
    local path='xr_ai/tests/scenarios_'..os.date('%Y%m%d_%H%M%S')..'.json'
    file.Write(path,util.TableToJSON(s.report,true)); run=nil
    say(s.player,'Report: garrysmod/data/'..path)
    end)
end
local function spawn(class,pos,model)
    local e=ents.Create(class); if not IsValid(e) then error('entity creation failed: '..class) end
    run.entities[#run.entities+1]=e
    if model then e:SetModel(model) end
    e:SetPos(pos); e:Spawn(); e:Activate()
    return e
end
local function ground(p)
    local tr=util.TraceLine({start=p+Vector(0,0,64),endpos=p-Vector(0,0,128),mask=MASK_NPCSOLID_BRUSHONLY})
    if not tr.Hit or tr.StartSolid or tr.HitNormal.z<0.95 or math.abs(tr.HitPos.z-p.z)>24 then return nil end
    return tr.HitPos+Vector(0,0,2)
end
local function empty(p)
    local t=util.TraceHull({start=p,endpos=p+Vector(0,0,1),mins=Vector(-24,-24,0),maxs=Vector(24,24,80),mask=MASK_NPCSOLID})
    return not (t.Hit or t.StartSolid or t.AllSolid)
end
local function step()
    local s=run; if not s then return end
    if not IsValid(s.player) or not XR_AI.Observer.Active(s.player) or not s.player:IsAdmin() or #player.GetAll()~=1 or XR_AI.IsPaused() or not XR_AI.Config.Enabled:GetBool() or not XR_AI.Config.Control:GetBool() or not XR_AI.Config.Groups:GetBool() or not XR_AI.Config.SquadTasks:GetBool() or not GetConVar('xr_ai_environment'):GetBool() or not GetConVar('xr_ai_spatial_selection'):GetBool() or not GetConVar('xr_ai_position_reservation'):GetBool() then finish('aborted: runtime conditions changed'); return end
    for _,n in ipairs(ents.FindByClass('npc_*')) do if n:IsNPC() and not s.owned[n] then finish('aborted: unrelated NPC appeared'); return end end
    local now=CurTime()
    if s.phase=='register' then
        local a,b=XR_AI.NPCs[s.a],XR_AI.NPCs[s.b]
        if not a or not b then if now>s.deadline then result('registration','FAIL'); finish('registration timeout') end; return end
        result('registration','PASS'); s.group=XR_AI.NewFixedSquadID(); XR_AI.SetFixedSquad(s.a,s.group,'scenario'); XR_AI.SetFixedSquad(s.b,s.group,'scenario'); a.commandPreference='commander'; b.commandPreference='deputy'; s.phase='leader'; s.deadline=now+8
    elseif s.phase=='leader' then
        local a,b=XR_AI.NPCs[s.a],XR_AI.NPCs[s.b]
        if a and b and a.commandRole=='commander' and b.commandRole=='deputy' and a.groupId==s.group and b.groupId==s.group then
            result('leadership_initial','PASS')
            -- Synchronous fixture uses actual group membership, then restores state before yielding.
            local R=XR_AI.PositionReservation; local oldA,oldB,oldR,oldAction=a.squadOrder,b.squadOrder,a.positionReservation,b.action
            local stamp=XR_AI.Now(); local ev={pos=s.goal}; local other={pos=s.goal}
            local ok,err=xpcall(function()
                a.squadOrder={group=s.group,id=-1,duty='REGROUP',event=ev,updated=stamp}
                b.squadOrder={group=s.group,id=-1,duty='REGROUP',event=other,updated=stamp}; b.action='REGROUP'
                a.positionReservation={group=s.group,task=-1,event=ev,pos=s.goal}
                assert(not R.Available(s.b,b,s.goal,stamp),'overlap permitted')
                assert(R.Available(s.b,b,s.alt,stamp),'separate position rejected')
            end,debug.traceback)
            a.squadOrder,b.squadOrder,a.positionReservation,b.action=oldA,oldB,oldR,oldAction
            result('reservation_live',ok and 'PASS' or 'FAIL',not ok and err or nil)
            s.a:Remove(); s.phase='succession'; s.deadline=now+8
        elseif now>s.deadline then result('leadership_initial','FAIL'); finish('leadership timeout') end
    elseif s.phase=='succession' then
        local b=XR_AI.NPCs[s.b]
        if b and b.commandRole=='commander' then s.stable=s.stable or now; if now-s.stable<2.2 then return end
            result('leadership_succession','PASS'); s.phase='geometry'
        else s.stable=nil; if now>s.deadline then result('leadership_succession','FAIL'); finish('succession timeout') end end
    elseif s.phase=='geometry' then
        local n=s.b; local d=XR_AI.NPCs[n]; if not d then error('test NPC removed') end
        -- Test fixture is isolated from live perception; records are deliberately seeded.
        local fixture={environment={memory={}}}; local stamp=XR_AI.Now(); local M=XR_AI.SpatialMemory
        M.Put(fixture.environment.memory,{pos=s.alt,time=stamp,source='local',walkable=true,slope=1},stamp)
        local direct,diag=XR_AI.FindGround(n,s.goal,fixture,stamp)
        result('valid_goal_preserved',direct and diag.selection=='requested' and 'PASS' or 'FAIL',diag)
        local prop=spawn('prop_physics',s.goal+Vector(0,0,24),'models/hunter/blocks/cube1x1x1.mdl'); local phys=prop:GetPhysicsObject(); if IsValid(phys) then phys:EnableMotion(false) end
        s.blocker=prop; s.phase='blocked'; s.deadline=now+0.5; s.fixture=fixture
    elseif s.phase=='blocked' and now>=s.deadline then
        local dest,diag=XR_AI.FindGround(s.b,s.goal,s.fixture,XR_AI.Now())
        result('memory_alternative_live_geometry',dest and diag.selection=='memory' and 'PASS' or 'FAIL',diag)
        local prop=spawn('prop_physics',s.alt+Vector(0,0,24),'models/hunter/blocks/cube1x1x1.mdl'); local phys=prop:GetPhysicsObject(); if IsValid(phys) then phys:EnableMotion(false) end
        s.blocker2=prop; s.phase='revalidate'; s.deadline=now+0.5
    elseif s.phase=='revalidate' and now>=s.deadline then
        local _,diag=XR_AI.FindGround(s.b,s.goal,s.fixture,XR_AI.Now()); result('memory_revalidation',diag.memoryCandidates==1 and diag.selection~='memory' and 'PASS' or 'FAIL',diag)
        s.blocker:Remove(); s.blocker2:Remove(); s.phase='natural'; s.deadline=now+12
    elseif s.phase=='natural' then
        -- Use only real scanner records; never insert a sample into the live memory.
        local d=XR_AI.NPCs[s.b]; local stamp=XR_AI.Now()
        for _,r in pairs(d and d.environment and d.environment.memory or {}) do
            if r.source=='local' and r.walkable and XR_AI.SpatialMemory.Quality(r,stamp)>=0.5 and r.pos:Distance(s.b:GetPos())>=120 then
                local q=ground(r.pos+Vector(96,0,0))
                if q and empty(q) and q:Distance(s.b:GetPos())>=100 and q:Distance(s.player:GetPos())>=80 and empty(r.pos) then
                    local direct,diag=XR_AI.FindGround(s.b,q,d,stamp)
                    if direct and diag.selection=='requested' then
                        local prop=spawn('prop_physics',q+Vector(0,0,24),'models/hunter/blocks/cube1x1x1.mdl'); local phys=prop:GetPhysicsObject(); if IsValid(phys) then phys:EnableMotion(false) end
                        s.naturalProp=prop; s.naturalGoal=q; s.phase='natural_check'; s.deadline=now+0.5; return
                    end
                end
            end
        end
        if now>=s.deadline then result('natural_memory_selection','SKIP','no suitable naturally observed sample on this test area'); s.phase='move'; s.deadline=now+0.5 end
    elseif s.phase=='natural_check' and now>=s.deadline then
        local d=XR_AI.NPCs[s.b]; local dest,diag=XR_AI.FindGround(s.b,s.naturalGoal,d,XR_AI.Now())
        local status=diag.selection=='memory' and dest and 'PASS' or (diag.blocked==0 or diag.memoryCandidates==0) and 'SKIP' or 'FAIL'
        result('natural_memory_selection',status,diag); s.naturalProp:Remove(); s.phase='move'; s.deadline=now+0.5
    elseif s.phase=='move' and now>=s.deadline then
        local dest,diag=XR_AI.FindGround(s.b,s.goal,nil,XR_AI.Now()); if not dest then result('engine_movement','SKIP',diag); finish('invalid movement goal'); return end
        -- Real XR observer order, singleton slot is +144 along X.
        local d=XR_AI.NPCs[s.b]; s.arrivedBefore=(d.outcomes and d.outcomes.ARRIVED) or 0
        local ok,msg=XR_AI.Observer.Set(s.player,s.group,'move',s.goal-Vector(144,0,0),'run')
        if not ok then result('engine_movement','FAIL',msg); finish('order rejected'); return end
        s.intent=XR_AI.Observer.Intent(s.group); s.destination=dest; s.phase='arrival'; s.deadline=now+45
    elseif s.phase=='arrival' then
        if not IsValid(s.b) then result('engine_movement','FAIL','NPC removed'); finish('movement failed'); return end
        local d=XR_AI.NPCs[s.b]; if XR_AI.Observer.Intent(s.group)~=s.intent then finish('aborted: test order replaced'); return end
        local dist=s.b:GetPos():Distance(s.destination)
        if d and d.outcomes and (d.outcomes.ARRIVED or 0)>s.arrivedBefore and dist<=128 then result('engine_movement','PASS',{distance=dist}); finish('completed')
        elseif now>s.deadline then result('engine_movement','FAIL',{distance=dist}); finish('movement timeout') end
    end
end
concommand.Add('xr_ai_test_scenarios',function(p,_,args)
    if not IsValid(p) or not p:IsAdmin() then return end
    if args[1]=='stop' then if run and run.player==p then finish('cancelled') end; return end
    if run or (XR_AI.StressTests and XR_AI.StressTests.Active()) or (XR_AI.CombatBenchmark and XR_AI.CombatBenchmark.Active()) then say(p,'Another test is active; wait for its report or stop it.'); return end
    local missing={}
    if not XR_AI.Observer or not XR_AI.Observer.Active(p) then missing[#missing+1]='xr_ai_observer enter' end
    if #player.GetAll()~=1 then missing[#missing+1]='exactly one player' end
    if #ents.FindByClass('npc_*')>0 then missing[#missing+1]='empty map (remove NPCs)' end
    if XR_AI.IsPaused() then missing[#missing+1]='ai_disabled 0' end
    for _,key in ipairs({'enabled','control','groups','squad_tasks','position_reservation','environment','spatial_selection'}) do
        local cv=GetConVar('xr_ai_'..key); if not cv or not cv:GetBool() then missing[#missing+1]='xr_ai_'..key..' 1' end
    end
    if #missing>0 then say(p,'Missing: '..table.concat(missing,'; ')); return end
    local tr=p:GetEyeTrace(); local anchors={}
    if tr.HitWorld and not tr.HitSky and tr.HitPos:Distance(p:GetPos())<=4096 then anchors[#anchors+1]=tr.HitPos end
    local down=util.TraceLine({start=p:GetPos(),endpos=p:GetPos()-Vector(0,0,4096),mask=MASK_NPCSOLID_BRUSHONLY,filter=p})
    if down.HitWorld and not down.HitSky and not down.StartSolid then anchors[#anchors+1]=down.HitPos end
    local rejected={ground=0,occupied=0,nearPlayer=0,corridor=0}
    local points,attempts,origin=XR_AI.TestSite.Find(anchors,function(candidate)
        local center=ground(candidate)
        if not center then rejected.ground=rejected.ground+1; return end
        local result={}
        for i,offset in ipairs({Vector(-256,0,0),Vector(-256,96,0),Vector(96,0,0),Vector(96,96,0)}) do
            local q=ground(center+offset)
            if not q then rejected.ground=rejected.ground+1; return end
            if not empty(q) then rejected.occupied=rejected.occupied+1; return end
            if q:Distance(p:GetPos())<80 then rejected.nearPlayer=rejected.nearPlayer+1; return end
            result[i]=q
        end
        -- Keep the baseline movement fixture geometrically clear; no claim of nodegraph reachability.
        local corridor=util.TraceHull({start=result[2],endpos=result[3],mins=Vector(-17,-17,0),maxs=Vector(17,17,74),mask=MASK_NPCSOLID})
        if corridor.Hit or corridor.StartSolid or corridor.AllSolid then rejected.corridor=rejected.corridor+1; return end
        return result
    end)
    if not points then say(p,string.format('No test site (%d candidates; ground %d, occupied %d, near player %d, corridor %d). Aim at floor or move to another area.',attempts,rejected.ground,rejected.occupied,rejected.nearPlayer,rejected.corridor)); return end
    run={player=p,full=args[1]=="full",entities={},owned={},phase='register',deadline=CurTime()+8,goal=points[3],alt=points[4],report={version=XR_AI.Version,map=game.GetMap(),suite='scenarios',fixtureMemory=true,site={attempts=attempts,origin={x=origin.x,y=origin.y,z=origin.z},rejected=rejected},tests={},summary={PASS=0,FAIL=0,SKIP=0}}}
    local ok,err=xpcall(function()
        run.a=spawn('npc_combine_s',points[1]); run.owned[run.a]=true
        run.b=spawn('npc_combine_s',points[2]); run.owned[run.b]=true
        -- Keep the test player neutral without changing their faction.
        run.a:AddEntityRelationship(p,D_NU,99); run.b:AddEntityRelationship(p,D_NU,99)
    end,debug.traceback)
    if not ok then result('setup','FAIL',err); finish('setup error'); return end
    say(p,'Started. Test site found after '..attempts..' candidate(s). Stay away from fixtures; use xr_ai_test_scenarios stop to cancel.')
    timer.Create('XR_AI.ScenarioStep',0.2,0,function() local good,e=xpcall(step,debug.traceback); if not good and run then result('scenario_error','FAIL',e); finish('error') end end)
end)
hook.Add('PreCleanupMap','XR_AI.ScenarioCleanup',function() if run then finish('map cleanup') end end)
hook.Add('PlayerDisconnected','XR_AI.ScenarioDisconnect',function(p) if run and run.player==p then finish('player disconnected') end end)
