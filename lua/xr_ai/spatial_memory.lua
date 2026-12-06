-- Bounded, simulation-time memory. Shared observations never become local observations.
local M={TTL=45,Limit=48,Cell=128}
XR_AI.SpatialMemory=M
function M.Key(p)
    return math.floor(p.x/M.Cell)..':'..math.floor(p.y/M.Cell)..':'..math.floor(p.z/M.Cell)
end
function M.Prune(memory,now)
    for key,r in pairs(memory) do if now-r.time>M.TTL then memory[key]=nil end end
end
function M.Put(memory,r,now)
    if now-r.time>M.TTL then return false end
    local key=M.Key(r.pos); local old=memory[key]
    if old and (old.time>r.time or (old.time==r.time and old.source=='local')) then return false end
    memory[key]=r
    local count,oldest,oldkey=0,math.huge,nil
    for k,v in pairs(memory) do
        count=count+1
        if k~=key and v.time<oldest then oldest,oldkey=v.time,k end
    end
    if count>M.Limit and oldkey then memory[oldkey]=nil end
    return true
end
function M.Score(r)
    if not r.walkable then return 0 end
    return math.max(0,math.min(1,0.65+0.35*(r.slope or 0)))
end

-- Pure geometry classification; no inference about unseen areas or route connectivity.
function M.Classify(r)
    if not r.walkable then return (r.slope or 0)<0.7 and 'steep' or 'blocked' end
    if r.obstacle then return 'boundary' end
    if (r.slope or 0)<0.90 then return 'incline' end
    return 'open_sample'
end
function M.Quality(r,now)
    local freshness=math.max(0,math.min(1,1-(now-r.time)/M.TTL))
    local confidence=freshness*(r.source=='local' and 1 or 0.75)
    return M.Score(r)*confidence,confidence
end
function M.Summarize(memory,now)
    local out={open_sample=0,boundary=0,incline=0,steep=0,blocked=0,quality=0,confidence=0,count=0}
    for _,r in pairs(memory) do
        if now-r.time<=M.TTL then
            local kind=M.Classify(r); local q,c=M.Quality(r,now)
            out[kind]=out[kind]+1; out.count=out.count+1
            out.quality=out.quality+q; out.confidence=out.confidence+c
        end
    end
    if out.count>0 then out.quality=out.quality/out.count; out.confidence=out.confidence/out.count end
    return out
end
