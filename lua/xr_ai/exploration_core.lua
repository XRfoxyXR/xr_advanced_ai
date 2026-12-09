-- Pure, bounded exploration of already observed game geometry.
local E={Limit=32,VisitTTL=90,ObserveTime=2,RetryDelay=8}
function E.New() return {visited={},completed=0,failed=0,next=0} end
function E.Prune(s,now)
    for k,t in pairs(s.visited) do if now-t>=E.VisitTTL then s.visited[k]=nil end end
end
function E.Mark(s,key,now)
    s.visited[key]=now
    local n,old,kold=0,math.huge,nil
    for k,t in pairs(s.visited) do n=n+1; if k~=key and t<old then old,kold=t,k end end
    if n>E.Limit and kold then s.visited[kold]=nil end
end
function E.Select(s,candidates,now)
    local best
    for _,r in ipairs(candidates) do
        if r.localSeen and r.walkable and r.age>=0 and r.age<=15 and r.distance>=160 and r.distance<=400 and r.height<=48 and not s.visited[r.key] and not r.reserved then
            local score=r.quality-(r.factionVisited and 1.1 or 0)
            local bestScore=best and (best.quality-(best.factionVisited and 1.1 or 0))
            if not best or score>bestScore or (score==bestScore and r.key<best.key) then best=r end
        end
    end
    return best
end
function E.Start(s,r,now)
    s.task={key=r.key,pos=r.pos,time=now,phase='TRAVEL',deadline=now+35}; return s.task
end
function E.Stop(s,now,result)
    local t=s.task; if not t then return end
    if result=='DONE' then E.Mark(s,t.key,now); s.completed=s.completed+1
    elseif result=='FAILED' then E.Mark(s,t.key,now); s.failed=s.failed+1 end
    s.last=result; s.lastTime=now; s.task=nil; s.next=now+E.RetryDelay
end
function E.Arrive(s,now,scans)
    if s.task and s.task.phase=='TRAVEL' then s.task.phase='OBSERVE'; s.task.observeUntil=now+E.ObserveTime; s.task.scans=scans; s.task.deadline=now+8 end
end
function E.Tick(s,now,scans)
    local t=s.task; if not t then return end
    if t.phase=='OBSERVE' and now>=t.observeUntil and scans>t.scans then E.Stop(s,now,'DONE')
    elseif now>=t.deadline then E.Stop(s,now,'FAILED') end
end
return E
