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
