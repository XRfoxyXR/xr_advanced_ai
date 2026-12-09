-- Local geometric sensing, not a global map or replacement for Source route planning.
local E={}; XR_AI.Environment=E
local M=XR_AI.SpatialMemory
local enabled=CreateConVar('xr_ai_environment','1',FCVAR_ARCHIVE,'Local environment sensing',0,1)
local tick,used=-1,0
local function state(d)
    d.environment=d.environment or {memory={},sector=0,scans=0,shared=0,traces=0,rejected={}}
    return d.environment
end
local function probe(npc,dir,range)
    local eye=npc:EyePos()
    local ray=util.TraceLine({start=eye,endpos=eye+dir*range,filter=npc,mask=MASK_NPCSOLID})
    if ray.StartSolid or ray.AllSolid or ray.HitSky then return nil,1,"invalid_ray" end
    if ray.Hit and eye:Distance(ray.HitPos)<=40 then return nil,1,"invalid_ray" end
    local q=ray.Hit and ray.HitPos-dir*40 or ray.HitPos
    local ground=util.TraceLine({start=q,endpos=q-Vector(0,0,180),filter=npc,mask=MASK_NPCSOLID_BRUSHONLY})
    if not ground.Hit or ground.StartSolid or ground.AllSolid or ground.HitSky then return nil,2,"no_ground" end
    local p=ground.HitPos+Vector(0,0,2)
    local los=util.TraceLine({start=eye,endpos=p+Vector(0,0,16),filter=npc,mask=MASK_NPCSOLID})
    if los.Hit or los.StartSolid or los.AllSolid then return nil,3,"occluded" end
    local mins,maxs=npc:OBBMins(),npc:OBBMaxs()
    local dest=p-Vector(0,0,mins.z)
    local hull=util.TraceHull({start=dest,endpos=dest+Vector(0,0,1),mins=mins,maxs=maxs,filter=npc,mask=MASK_NPCSOLID})
    return {pos=p,slope=ground.HitNormal.z,walkable=ground.HitNormal.z>=0.7 and not (hull.Hit or hull.StartSolid or hull.AllSolid),obstacle=ray.Hit,clearance=eye:Distance(ray.HitPos)},4
end
local function share(npc,d,s,now)
    if not XR_AI.Config.Groups:GetBool() or not XR_AI.Config.Social:GetBool() or not d.groupId then return end
    local inspected=0
    for peer in pairs(XR_AI.GroupMembers(d)) do
        inspected=inspected+1; if inspected>16 then break end
        local pd=XR_AI.NPCs[peer]
        if peer~=npc and IsValid(peer) and pd and pd.groupId==d.groupId and pd.profile.name==d.profile.name and peer:Health()>0 and peer:GetPos():DistToSqr(npc:GetPos())<=XR_AI.Config.GroupRadius^2 and npc:Visible(peer) then
            local ps=pd.environment; local r=ps and ps.lastLocal
            if r and now-r.time<=M.TTL then
                local copy={pos=r.pos,time=r.time,source='shared',slope=r.slope,walkable=r.walkable,obstacle=r.obstacle,clearance=r.clearance,score=r.score}
                if M.Put(s.memory,copy,now) then s.shared=s.shared+1 end
            end
        end
    end
end
function E.Update(npc,d,now)
    if not enabled:GetBool() then d.environment=nil; return end
    local s=state(d)
    if now<(s.nextScan or 0) then return end
    local t=engine.TickCount(); if tick~=t then tick=t; used=0 end
    if used>=4 then return end
    used=used+1; s.nextScan=now+0.35
    M.Prune(s.memory,now)
    -- Alternate near/far samples inside the existing 110 degree view cone.
    local sector=s.sector%10; s.sector=s.sector+1
    local a=math.rad(npc:EyeAngles().y+((sector%5)-2)*22)
    local r,n,rejection=probe(npc,Vector(math.cos(a),math.sin(a),0),sector<5 and 160 or 320)
    s.scans=s.scans+1; s.traces=s.traces+n
    s.rejected=s.rejected or {}
    if rejection then s.rejected[rejection]=(s.rejected[rejection] or 0)+1 end
    if r then
        r.time=now; r.source='local'; r.score=M.Score(r)
        M.Put(s.memory,r,now); s.lastLocal=r; s.localObservations=(s.localObservations or 0)+1
        if XR_AI.FactionKnowledge then XR_AI.FactionKnowledge.PublishLocal(d,r,now) end
    end
    if now>=(s.nextShare or 0) then s.nextShare=now+2; share(npc,d,s,now) end
end
function E.Navigation(d,diag,now)
    if not enabled:GetBool() then return end
    local s=state(d)
    -- Executor diagnostics are kept separate from perceived spatial memory.
    s.lastNavigation={result=diag.result,selection=diag.selection,memoryCandidates=diag.memoryCandidates,memorySource=diag.memorySource,memoryQuality=diag.memoryQuality,attempts=diag.attempts,reserved=diag.reserved,blocked=diag.blocked,steep=diag.steep,noGround=diag.noGround,time=now}
end
function E.Snapshot(d,detail)
    local s=d.environment; if not s or not enabled:GetBool() then return nil end
    local now=XR_AI.Now(); local out={localObservations=s.localObservations or 0,scans=s.scans,traces=s.traces,shared=s.shared,localCount=0,sharedCount=0,walkable=0,lastNavigation=s.lastNavigation}
    out.assessment=M.Summarize(s.memory,now); out.rejected=table.Copy(s.rejected or {})
    if detail then out.points={} end
    for _,r in pairs(s.memory) do
        if now-r.time<=M.TTL then
            if r.source=='local' then out.localCount=out.localCount+1 else out.sharedCount=out.sharedCount+1 end
            if r.walkable then out.walkable=out.walkable+1 end
            if detail then out.points[#out.points+1]={pos=r.pos,source=r.source,walkable=r.walkable,obstacle=r.obstacle,score=r.score,age=now-r.time,kind=M.Classify(r),quality=M.Quality(r,now)} end
        end
    end
    return out
end
util.AddNetworkString('XR_AI_EnvironmentView')
concommand.Add('xr_ai_environment_inspect',function(p)
    if not IsValid(p) or not p:IsAdmin() then return end
    if (p.XREnvInspect or 0)>CurTime() then return end; p.XREnvInspect=CurTime()+1
    local n=p:GetEyeTrace().Entity; local d=XR_AI.NPCs[n]
    local snap=d and E.Snapshot(d,true)
    if not snap then p:ChatPrint('[XR AI] Наведи прицел на NPC с пространственной памятью.'); return end
    snap.id=d.id
    net.Start('XR_AI_EnvironmentView'); net.WriteTable(snap); net.Send(p)
end)
