-- Reservations are scoped to a current group task; never grant knowledge of unseen terrain.
local R={Separation=64}; XR_AI.PositionReservation=R
local enabled=CreateConVar('xr_ai_position_reservation','1',FCVAR_ARCHIVE,'Separate squad movement destinations',0,1)
function R.Conflict(pos,other)
    return math.abs(pos.z-other.z)<48 and (pos.x-other.x)^2+(pos.y-other.y)^2<R.Separation^2
end
function R.Active(r,order,group)
    return r and order and order.duty=='REGROUP' and order.event and r.group==group and order.group==group and r.task==order.id and r.event==order.event
end
function R.Available(npc,d,pos,now)
    local o=d and d.squadOrder
    if not enabled:GetBool() or not d or d.action~='REGROUP' or not o or o.duty~='REGROUP' or not o.event or not XR_AI.Config.Groups:GetBool() or not XR_AI.Config.SquadTasks:GetBool() or o.group~=d.groupId or now-o.updated>2.5 then return true end
    for peer in pairs(XR_AI.GroupMembers(d)) do
        local pd=XR_AI.NPCs[peer]
        if peer~=npc and IsValid(peer) and peer:Health()>0 and pd and pd.groupId==d.groupId then
            local r=pd.positionReservation
            if R.Active(r,pd.squadOrder,pd.groupId) and r.task==o.id and now-pd.squadOrder.updated<=2.5 and R.Conflict(pos,r.pos) then return false end
        end
    end
    return true
end
function R.Commit(d,pos,now)
    local o=d.squadOrder
    if enabled:GetBool() and d.action=='REGROUP' and o and o.duty=='REGROUP' and o.event and o.group==d.groupId and now-o.updated<=2.5 then
        d.positionReservation={group=d.groupId,task=o.id,event=o.event,pos=pos}
    end
end
function R.Clear(d) d.positionReservation=nil end
-- Diagnostic collective view only: no extra sensing, no distribution of unseen samples.
function R.Summary(g,now)
    local combined={}; local reservations=0; local M=XR_AI.SpatialMemory
    if not GetConVar('xr_ai_environment'):GetBool() then return nil end
    for n in pairs(g.members) do
        local d=XR_AI.NPCs[n]
        if IsValid(n) and n:Health()>0 and d and d.groupId==g.id then
            if R.Active(d.positionReservation,d.squadOrder,d.groupId) and now-d.squadOrder.updated<=2.5 then reservations=reservations+1 end
            for key,r in pairs(d.environment and d.environment.memory or {}) do
                if r.source=='local' and now-r.time<=M.TTL then
                    local old=combined[key]
                    if not old or r.time>old.time then combined[key]=r end
                end
            end
        end
    end
    local out=M.Summarize(combined,now); out.reservations=reservations; return out
end
