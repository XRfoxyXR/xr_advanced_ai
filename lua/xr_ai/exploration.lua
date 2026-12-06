local E=include('xr_ai/exploration_core.lua'); XR_AI.Exploration=E
local function activeTest()
    for _,name in ipairs({'Scenarios','StressTests','CombatBenchmark'}) do local t=XR_AI[name]; if t and t.Active() then return true end end
    return false
end
local function emit(d,s,previous)
    if s.last~=previous or (s.task==nil and s.last) then XR_AI.Event(d,"exploration: "..s.last) end
end
local function stop(d,s,now,result) E.Stop(s,now,result); emit(d,s,nil) end
local function eligible(n,d,order,scores,report)
    local C=XR_AI.Config
    return C.Agent:GetBool() and C.Exploration:GetBool() and C.Control:GetBool() and GetConVar('xr_ai_environment'):GetBool()
        and not activeTest() and not d.stableContact and not IsValid(n:GetEnemy()) and not report and not d.heard and not d.memoryAge
        and not (order and (order.manual or order.secure or order.playerRegroup or order.duty~='WAIT'))
        and scores.HEAL==0 and scores.REST==0 and d.health>=.6 and d.motivation and d.motivation.danger<.15 and d.motivation.fatigue<.45
end
function E.Offer(n,d,now,order,scores,report)
    scores.EXPLORE=0
    local s=d.exploration
    if not eligible(n,d,order,scores,report) then if s and s.task then stop(d,s,now,'CANCELLED') end; return end
    if not d.environment then return end
    s=s or E.New(); d.exploration=s
    local scans=d.environment.localObservations or 0
    if s.task and s.task.phase=='OBSERVE' and n:GetPos():DistToSqr(s.task.pos)>96^2 then stop(d,s,now,'FAILED') end
    local previous=s.task
    E.Tick(s,now,scans)
    if previous and not s.task then emit(d,s,nil) end
    if not s.task and now>=s.next then
        local curiosity=d.personality.curiosity or 0
        local min=d.specialization=='scout' and .2 or .65
        if curiosity<min then return end
        E.Prune(s,now)
        local candidates={}; local pos=n:GetPos()
        for k,r in pairs(d.environment.memory) do
            local dist=math.sqrt(pos:DistToSqr(r.pos))
            candidates[#candidates+1]={key=k,pos=r.pos,localSeen=r.source=='local',walkable=r.walkable,age=now-r.time,distance=dist,height=math.abs(pos.z-r.pos.z),quality=XR_AI.SpatialMemory.Quality(r,now)}
        end
        local r=E.Select(s,candidates,now)
        if r then E.Start(s,r,now); XR_AI.Event(d,"exploration: START") else s.next=now+2 end
    end
    if s.task then s.task.arrival=64; s.task.pace='walk'; scores.EXPLORE=math.max(scores.NATIVE+13,35); return s.task end
end
function E.Outcome(npc,d,result,now)
    local s=d.exploration; if not s or not s.task then return end
    if result=='ARRIVED' or result=='NEAR' then
        -- A geometrically adjusted destination may be far from the original point.
        if npc:GetPos():DistToSqr(s.task.pos)<=96^2 then E.Arrive(s,now,d.environment and d.environment.localObservations or 0); XR_AI.Event(d,"exploration: OBSERVE") else stop(d,s,now,'FAILED') end
    elseif result=='INTERRUPTED' or result=='RETARGETED' then stop(d,s,now,'CANCELLED')
    elseif result=='NO_GROUND' or result=='BLOCKED' or result=='STEEP' or result=='STUCK' or result=='TIMEOUT' then stop(d,s,now,'FAILED') end
end
function E.Snapshot(d)
    local s=d.exploration; if not s then return end
    local t=s.task; return {phase=t and t.phase or 'IDLE',key=t and t.key,completed=s.completed,failed=s.failed,last=s.last}
end
