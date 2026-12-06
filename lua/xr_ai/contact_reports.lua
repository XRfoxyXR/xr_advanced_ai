-- Shared observations are not personal sight and never become engine targets.
local R={TTL=5}; XR_AI.ContactReports=R
function R.Fresh(r,now)
    return r~=nil and r.time<=now and now-r.time<=R.TTL
end
function R.Choose(best,candidate,now)
    if not R.Fresh(candidate,now) then return best end
    if not best or candidate.time>best.time or (candidate.time==best.time and candidate.sender<best.sender) then return candidate end
    return best
end
function R.Update(npc,d,now)
    local C=XR_AI.Config
    if not C.ContactReports:GetBool() or not C.Groups:GetBool() or not C.Social:GetBool() then d.allyContact=nil; return end
    local best
    for peer in pairs(XR_AI.GroupMembers(d)) do
        local p=XR_AI.NPCs[peer]
        if peer~=npc and IsValid(peer) and peer:Health()>0 and p and p.groupId==d.groupId and d.groupId and npc:GetPos():DistToSqr(peer:GetPos())<=C.GroupRadius^2 then
            local r=p.directReport
            if R.Fresh(r,now) and r.group==d.groupId and XR_AI.IsHostile(npc,r.enemy) then best=R.Choose(best,r,now) end
        end
    end
    local old=d.allyContact
    d.allyContact=best
    if best and (not old or old.sender~=best.sender or old.enemy~=best.enemy) then XR_AI.Event(d,'ally contact report from #'..best.sender) end
end
function R.Publish(npc,d,now)
    if not XR_AI.Config.ContactReports:GetBool() or not d.groupId then d.directReport=nil; return end
    if IsValid(d.target) and d.memory[d.target] then
        local r=d.memory[d.target]
        d.directReport={enemy=d.target,pos=Vector(r.pos.x,r.pos.y,r.pos.z),time=r.time,sender=npc:EntIndex(),group=d.groupId}
    end
end
function R.Snapshot(d,now)
    local r=d.allyContact
    if R.Fresh(r,now) then return {sender=r.sender,age=now-r.time,position={x=r.pos.x,y=r.pos.y,z=r.pos.z}} end
end
