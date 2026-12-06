-- Rank only observed, fresh local samples near the requested game destination.
local S={Radius=160,Height=48,MinimumQuality=0.25,Limit=4}
XR_AI.SpatialSelection=S
local M=XR_AI.SpatialMemory
local enabled=CreateConVar('xr_ai_spatial_selection','1',FCVAR_ARCHIVE,'Use remembered alternatives for invalid movement destinations',0,1)
function S.Rank(memory,target,now)
    local out={}
    for key,r in pairs(memory or {}) do
        local q=M.Quality(r,now)
        local distance=r.pos:DistToSqr(target)
        if r.walkable and q>=S.MinimumQuality and distance<=S.Radius^2 and math.abs(r.pos.z-target.z)<=S.Height then
            out[#out+1]={record=r,key=key,quality=q,score=q-0.5*math.sqrt(distance)/S.Radius}
        end
    end
    table.sort(out,function(a,b) if a.score==b.score then return a.key<b.key end return a.score>b.score end)
    while #out>S.Limit do table.remove(out) end
    return out
end
function S.Candidates(data,target,now)
    local sense=GetConVar('xr_ai_environment')
    if not enabled:GetBool() or not sense or not sense:GetBool() or not data or not data.environment then return {} end
    return S.Rank(data.environment.memory,target,now)
end
