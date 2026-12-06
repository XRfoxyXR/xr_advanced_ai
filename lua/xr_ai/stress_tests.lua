-- Opt-in benchmark. No existing NPCs, one observer administrator, no persistent changes.
local B={}; XR_AI.StressTests=B
local run,serial=nil,0
local function say(p,msg) if IsValid(p) then p:ChatPrint('[XR AI Stress] '..msg) else print('[XR AI Stress] '..msg) end end
local function allowed(p)
    return IsValid(p) and p:IsAdmin() and XR_AI.Observer.Active(p) and #player.GetAll()==1 and not XR_AI.IsPaused() and GetConVar('xr_ai_environment'):GetBool() and XR_AI.Config.Enabled:GetBool() and XR_AI.Config.Control:GetBool() and XR_AI.Config.Groups:GetBool()
end
function B.Active() return run~=nil end
function B.Record(n,d,elapsed)
    local s=run; if not s or s.phase~='measure' or not s.owned[n] then return end
    local m=s.metrics; m.decisions=m.decisions+1; m.cpu=m.cpu+elapsed; m.peak=math.max(m.peak,elapsed)
    s.seen[n]=(s.seen[n] or 0)+1
end
local function save(s,reason)
    s.report.reason=reason; file.CreateDir('xr_ai'); file.CreateDir('xr_ai/tests'); serial=serial+1
    local path='xr_ai/tests/stress_'..os.date('%Y%m%d_%H%M%S')..'_'..serial..'.json'
    file.Write(path,util.TableToJSON(s.report,true)); say(s.player,'Report: garrysmod/data/'..path)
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
    s.phase='finishing'; timer.Remove('XR_AI.StressStep'); cleanup(s)
    -- Verify actual removal after engine has processed the deletion queue.
    timer.Simple(0.5,function() s.report.cleanup=clean(s) and 'PASS' or 'FAIL'; run=nil; save(s,reason) end)
end
local function ground(p)
    local t=util.TraceLine({start=p+Vector(0,0,48),endpos=p-Vector(0,0,80),mask=MASK_NPCSOLID_BRUSHONLY})
    if not t.Hit or t.StartSolid or t.AllSolid or t.HitSky or t.HitNormal.z<0.95 or math.abs(t.HitPos.z-p.z)>24 then return end
    local q=t.HitPos+Vector(0,0,2)
    local h=util.TraceHull({start=q,endpos=q+Vector(0,0,1),mins=Vector(-24,-24,0),maxs=Vector(24,24,80),mask=MASK_NPCSOLID})
    if not h.Hit and not h.StartSolid and not h.AllSolid then return q end
end
local function points(origin,p,n)
    local out={}; local width=math.ceil(math.sqrt(n))
    for y=0,width-1 do for x=0,width-1 do
        local q=ground(origin+Vector((x-(width-1)/2)*112,(y-(width-1)/2)*112,0))
        if q and q:Distance(p:GetPos())>=96 then out[#out+1]=q end
        if #out==n then return out end
    end end
    return nil
end
local function nextStage(s)
    s.index=s.index+1; local n=s.levels[s.index]
    if not n then finish('completed'); return end
    s.points=points(s.origin,s.player,n)
    if not s.points then s.report.stages[#s.report.stages+1]={npc=n,status='SKIP',reason='insufficient flat clear floor'}; s.phase='next'; return end
    s.n=n; s.entities={}; s.owned={}; s.groups={}; s.phase='spawn'; s.deadline=SysTime()+30
end
local function step()
    local s=run; if not s then return end
    if not allowed(s.player) then finish('runtime conditions changed'); return end
    for _,e in ipairs(ents.FindByClass('npc_*')) do if e:IsNPC() and not s.owned[e] then finish('unrelated NPC appeared'); return end end
    if s.phase=='next' then nextStage(s); return end
    if s.phase=='spawn' then
        if SysTime()>s.deadline then error('spawn timeout') end
        for i=1,4 do
            local idx=#s.entities+1; if idx>s.n then break end
            local e=ents.Create('npc_combine_s'); if not IsValid(e) then error('spawn failed') end
            s.entities[idx]=e; s.owned[e]=true; e:SetPos(s.points[idx]); e:Spawn(); e:Activate(); e:AddEntityRelationship(s.player,D_NU,99)
        end
        if #s.entities==s.n then s.phase='register'; s.deadline=SysTime()+15 end
    elseif s.phase=='register' then
        for _,e in ipairs(s.entities) do if not XR_AI.NPCs[e] then if SysTime()>s.deadline then error('registration timeout') end; return end end
        for i,e in ipairs(s.entities) do local k=math.ceil(i/5); s.groups[k]=s.groups[k] or XR_AI.NewFixedSquadID(); XR_AI.SetFixedSquad(e,s.groups[k],'stress') end
        s.phase='warmup'; s.deadline=SysTime()+4
    elseif s.phase=='warmup' and SysTime()>=s.deadline then
        s.phase='measure'; s.start=SysTime(); s.last=s.start; s.seen={}; s.metrics={decisions=0,cpu=0,peak=0,thinkSamples=0,thinkGapSum=0,thinkGapMax=0}; s.deadline=s.start+15
    elseif s.phase=='measure' and SysTime()>=s.deadline then
        local m=s.metrics; local active,scans,mem,registered,grouped,minUpdates,maxUpdates=0,0,0,0,0,math.huge,0
        for i,e in ipairs(s.entities) do local d=XR_AI.NPCs[e]; if IsValid(e) and d then registered=registered+1; if d.groupId==s.groups[math.ceil(i/5)] then grouped=grouped+1 end; local updates=s.seen[e] or 0; minUpdates=math.min(minUpdates,updates); maxUpdates=math.max(maxUpdates,updates); if updates>0 then active=active+1 end; local env=d.environment; if env then scans=scans+env.scans; mem=math.max(mem,table.Count(env.memory)) end end end
        local duration=SysTime()-s.start
        s.report.stages[#s.report.stages+1]={npc=s.n,status=registered==s.n and grouped==s.n and active==s.n and mem<=48 and 'PASS' or 'FAIL',registered=registered,active=active,grouped=grouped,minUpdates=minUpdates==math.huge and 0 or minUpdates,maxUpdates=maxUpdates,groups=#s.groups,duration=duration,decisions=m.decisions,meanDecisionMs=m.decisions>0 and m.cpu*1000/m.decisions or 0,peakDecisionMs=m.peak*1000,cpuSeconds=m.cpu,thinkSamples=m.thinkSamples,meanThinkGapMs=m.thinkSamples>0 and m.thinkGapSum*1000/m.thinkSamples or 0,maxThinkGapMs=m.thinkGapMax*1000,scansSinceSpawn=scans,maxMemory=mem,luaMemoryKB=collectgarbage('count')}
        cleanup(s); s.phase='cleanup'; s.deadline=SysTime()+3
    elseif s.phase=='cleanup' then
        if clean(s) then s.report.stages[#s.report.stages].cleanup='PASS'; s.phase='next'
        elseif SysTime()>s.deadline then s.report.stages[#s.report.stages].cleanup='FAIL'; finish('cleanup timeout') end
    end
end
hook.Add('Think','XR_AI.StressTiming',function()
    local s=run; if not s or s.phase~='measure' then return end
    local now=SysTime(); local gap=now-s.last; s.last=now; local m=s.metrics
    m.thinkSamples=m.thinkSamples+1; m.thinkGapSum=m.thinkGapSum+gap; m.thinkGapMax=math.max(m.thinkGapMax,gap)
end)
concommand.Add('xr_ai_test_stress',function(p,_,args)
    if not IsValid(p) or not p:IsAdmin() then return end
    if args[1]=='stop' then if run and run.player==p then finish('cancelled') end; return end
    if run or XR_AI.Scenarios.Active() or (XR_AI.CombatBenchmark and XR_AI.CombatBenchmark.Active()) then say(p,'Another test is active; wait for its report or stop it.'); return end
    if not allowed(p) then say(p,'Requires one observer admin, enabled AI, environment, control and groups; no pause.'); return end
    if #ents.FindByClass('npc_*')>0 then say(p,'Test map contains NPCs. Use an empty test map.'); return end
    local tr=p:GetEyeTrace(); if not tr.HitWorld then say(p,'Aim at spacious flat world floor.'); return end
    local levels={10,25,50,100}; if args[1] then local n=tonumber(args[1]); if n~=10 and n~=25 and n~=50 and n~=100 then say(p,'Use 10, 25, 50 or 100.'); return end; levels={n} end
    run={player=p,origin=tr.HitPos,levels=levels,index=0,phase='next',entities={},owned={},report={version=XR_AI.Version,map=game.GetMap(),suite='stress',stages={},measurement='idle allied fixed squads; no combat or movement orders'}}
    timer.Create('XR_AI.StressStep',0.2,0,function() local ok,err=xpcall(step,debug.traceback); if not ok and run then run.report.error=err; finish('error') end end)
    say(p,'Started. Do not spawn entities. Use xr_ai_test_stress stop to cancel.')
end)
hook.Add('PreCleanupMap','XR_AI.StressCleanup',function() if run then finish('map cleanup') end end)
hook.Add('PlayerDisconnected','XR_AI.StressDisconnect',function(p) if run and run.player==p then finish('disconnect') end end)
