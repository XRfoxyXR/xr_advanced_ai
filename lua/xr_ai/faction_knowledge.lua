-- Abstract faction reporting channel, server only. No enemy tracking or global map import.
local M=include('xr_ai/faction_knowledge_core.lua')
local K={}; XR_AI.FactionKnowledge=K
local db=M.New()
local tick,used=-1,0
local function active()
    local C=XR_AI.Config
    if not C.FactionKnowledge:GetBool() or not C.Enabled:GetBool() or not C.Groups:GetBool() or not C.Social:GetBool() or XR_AI.IsPaused() then return false end
    for _,name in ipairs({'Scenarios','StressTests','CombatBenchmark'}) do local t=XR_AI[name]; if t and t.Active and t.Active() then return false end end
    return true
end
local function side(d) return d.profile and M.Side(d.profile.name) end
local function emit(event,s,id,r)
    if XR_AI.TelemetryKnowledge then XR_AI.TelemetryKnowledge(event,{side=s,id=id,source=r.source,kind=r.kind,owner=r.owner}) end
end
function K.ClearPoints() M.ClearPoints(db) end
function K.Reset() db=M.New() end
function K.Snapshot(now) return M.Summary(db,now or XR_AI.Now()) end
function K.PublishLocal(d,r,now)
    if not active() or not side(d) or not r or r.source~='local' then return false end
    local key=XR_AI.SpatialMemory.Key(r.pos)
    local ok=M.Put(db,side(d),'cells',key,{time=r.time,pos=r.pos,source=d.id,classification=XR_AI.SpatialMemory.Classify(r)},now)
    return ok
end
function K.Visit(d,task,now)
    if not active() or not side(d) or not task then return false end
    local r={time=now,pos=task.pos,source=d.id}
    local ok,new=M.Put(db,side(d),'visits',task.key,r,now)
    if ok and new then emit('area_visited',side(d),task.key,r) end
    return ok
end
function K.RecentVisit(d,key,now)
    if not active() then return false end
    return M.Get(db,side(d),'visits',key,now)~=nil
end
function K.Update(n,d,now)
    if not active() or not side(d) or not XR_AI.Sandbox or not XR_AI.Sandbox.Active() then return end
    if now<(d.knowledgeNext or 0) then return end
    local t=engine.TickCount(); if tick~=t then tick=t; used=0 end
    if used>=4 then return end
    used=used+1; d.knowledgeNext=now+1
    local rows=XR_AI.Sandbox.KnowledgeCandidates()
    if #rows==0 then return end
    local eye=n:EyePos(); local forward=n:EyeAngles():Forward()
    local range=math.min(1400,d.skills and d.skills.sightRange or XR_AI.Config.SightRange)
    local cosine=math.cos(math.rad(XR_AI.Config.FOV/2))
    for i=1,math.min(2,#rows) do
        local cursor=(d.knowledgeCursor or 0)%#rows+1; d.knowledgeCursor=cursor
        local p=rows[cursor]; local target=p.pos+Vector(0,0,32); local delta=target-eye; local dist=delta:LengthSqr()
        if dist<=range^2 and (dist<1 or forward:Dot(delta:GetNormalized())>=cosine) then
            local tr=util.TraceLine({start=eye,endpos=target,filter=n,mask=MASK_NPCSOLID})
            if not (tr.Hit or tr.StartSolid or tr.AllSolid or tr.HitSky) then
                local r={time=now,pos=p.pos,source=d.id,owner=p.owner,kind=p.kind,name=p.name}
                local ok,new=M.Put(db,side(d),'points',p.id,r,now)
                if ok and new then emit('point_observed',side(d),p.id,r) end
            end
        end
    end
end
-- Prune at simulation time, not wall time; paused worlds retain the same knowledge.
timer.Create('XR_AI.FactionKnowledge',2,0,function() M.Prune(db,XR_AI.Now()) end)
hook.Add('PostCleanupMap','XR_AI.FactionKnowledge',K.Reset)
cvars.AddChangeCallback('xr_ai_faction_knowledge',function(_,_,new) if new=='0' then K.Reset() end end,'XR_AI.FactionKnowledge')
concommand.Add('xr_ai_knowledge',function(p)
    if IsValid(p) and not p:IsAdmin() then return end
    local function say(msg) if IsValid(p) then p:PrintMessage(HUD_PRINTCONSOLE,msg) else print(msg) end end
    local data=K.Snapshot()
    for _,s in ipairs({'Combine','Resistance'}) do
        local r=data[s]
        say(string.format('[XR AI Knowledge] %s: cells=%d, visited=%d, known points=%d',s,r.cells,r.visits,r.points))
        for _,pt in ipairs(r.knownPoints) do
            say(string.format('  #%d %s %s owner=%s age=%.1fs confidence=%.2f',pt.id,pt.kind,pt.name,pt.owner,pt.age,pt.confidence))
        end
    end
end)
