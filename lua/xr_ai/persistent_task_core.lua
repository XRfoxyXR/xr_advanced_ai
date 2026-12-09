-- Pure lifecycle for bounded, server-owned game movement assignments.
local M={MaxFailures=3,RetryDelay=8,SuspendLimit=30,DriftDelay=5}
function M.Terminal(t)
    return t and (t.status=='COMPLETED' or t.status=='FAILED' or t.status=='CANCELLED')
end
function M.New(id,group,key,event,now)
    return {id=id,group=group,key=key,event=event,status='ASSIGNED',created=now,changed=now,failures=0,attempts=0}
end
function M.Transition(t,status,now,result)
    if not t or M.Terminal(t) then return false end
    if t.status==status then return false end
    t.status=status; t.changed=now; t.result=result
    if status=='SUSPENDED' then t.suspendedAt=t.suspendedAt or now
    else t.suspendedAt=nil end
    return true
end
function M.Ready(t,now)
    return t and not M.Terminal(t) and (not t.retryAt or now>=t.retryAt)
end
function M.Accept(t,now)
    if not M.Ready(t,now) or t.status=='RUNNING' or t.status=='ACCEPTED' then return false end
    return M.Transition(t,'ACCEPTED',now,'SELECTED')
end
function M.Issue(t,now)
    if not M.Ready(t,now) then return false end
    t.attempts=t.attempts+1; t.retryAt=nil
    return M.Transition(t,'RUNNING',now,'ISSUED')
end
function M.Suspend(t,now,reason)
    return M.Transition(t,'SUSPENDED',now,reason)
end
function M.Expired(t,now)
    return t and t.suspendedAt and now-t.suspendedAt>=M.SuspendLimit or false
end
function M.Result(t,result,now,near,temporary)
    if not t or M.Terminal(t) then return false end
    if result=='ARRIVED' or result=='NEAR' then
        if near then return M.Transition(t,'COMPLETED',now,result) end
        result='OUTSIDE_TARGET'
    end
    if result=='RETARGETED' or (result=='INTERRUPTED' and temporary) then
        return M.Suspend(t,now,result)
    end
    -- These are actual executor outcomes, not a score change or a missed schedule sample.
    if result~='INTERRUPTED' and result~='TIMEOUT' and result~='STUCK' and result~='NO_GROUND' and result~='BLOCKED' and result~='STEEP' and result~='RESERVED' and result~='OUTSIDE_TARGET' then return false end
    t.failures=t.failures+1
    if t.failures>=M.MaxFailures then return M.Transition(t,'FAILED',now,result) end
    t.retryAt=now+M.RetryDelay
    return M.Transition(t,'RETRY_WAIT',now,result)
end
function M.Reanchor(old,leader,distanceSquared,now)
    return not old or old.leader~=leader or (distanceSquared>=192^2 and now-old.time>=8) or distanceSquared>=400^2
end
return M
