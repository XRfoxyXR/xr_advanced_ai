-- Optional game-task adapter. Does not modify native combat, health or weapons.
local P=include('xr_ai/persistent_task_core.lua'); XR_AI.PersistentTasks=P
local C=XR_AI.Config
local function activeTest()
    for _,name in ipairs({'Scenarios','StressTests','CombatBenchmark'}) do
        local t=XR_AI[name]; if t and t.Active() then return true end
    end
    return false
end
function P.Enabled()
    return C.PersistentTasks:GetBool() and C.Enabled:GetBool() and C.Control:GetBool() and C.Groups:GetBool() and C.SquadTasks:GetBool() and not activeTest()
end
local function copyPos(p) return Vector(p.x,p.y,p.z) end
local function emit(n,d,t)
    if XR_AI.TelemetryPersistentTask then XR_AI.TelemetryPersistentTask(n,d,t) end
end
local function update(n,d,t,changed)
    if changed then emit(n,d,t) end
end
function P.Cancel(n,d,now,reason)
    local t=d.persistentTask
    if not t then return end
    update(n,d,t,P.Transition(t,'CANCELLED',now,reason)); d.persistentTask=nil
    if d.lastActionKey and string.sub(d.lastActionKey,1,8)=='REGROUP:' then d.lastActionKey=nil end
end
function P.Anchor(g,leader,now)
    local pos=leader:GetPos(); local old=g.persistentRally
    if P.Reanchor(old,leader:EntIndex(),old and old.pos:DistToSqr(pos) or 0,now) then
        g.persistentRally={leader=leader:EntIndex(),pos=copyPos(pos),time=now}
    end
    return g.persistentRally.pos
end
local function begin(n,d,o,key,now)
    d.persistentSerial=(d.persistentSerial or 0)+1
    o.event={pos=copyPos(o.event.pos),time=now,pace=o.event.pace,arrival=o.event.arrival}
    if d.lastActionKey and string.sub(d.lastActionKey,1,8)=='REGROUP:' then d.lastActionKey=nil end
    local t=P.New(d.persistentSerial,o.group,key,o.event,now)
    t.goalEpoch=o.goalEpoch
    d.persistentTask=t; emit(n,d,t); return t
end
-- Only autonomous game assignments are managed here; player commands keep their existing authority.
function P.Sync(n,d,o,reason,temporary,now)
    local t=d.persistentTask
    if not P.Enabled() or not o or (t and t.group~=o.group) then
        P.Cancel(n,d,now,'DISABLED_OR_GROUP_CHANGED'); t=nil
        if not P.Enabled() or not o then return end
    end
    local key
    if o.duty=='REGROUP' and o.event and not o.playerRegroup then
        if reason=='SPREAD' then key='RALLY:'..tostring(o.leader)
        elseif reason=='GAME_OBJECTIVE' and o.objective then key='OBJECTIVE:'..tostring(o.objective) end
    end
    if not key then
        if t and temporary and not P.Expired(t,now) then update(n,d,t,P.Suspend(t,now,'OTHER_GAME_STATE'))
        elseif t then
            if reason=='QUIET' and n:GetPos():DistToSqr(t.event.pos)<=(t.event.arrival or 128)^2 then
                update(n,d,t,P.Result(t,'NEAR',now,true,false))
            end
            P.Cancel(n,d,now,'ASSIGNMENT_ENDED')
        end
        return
    end
    if t and (t.key~=key or t.goalEpoch~=o.goalEpoch or t.event.pos:DistToSqr(o.event.pos)>=64^2 or P.Expired(t,now)) then
        P.Cancel(n,d,now,'REPLACED'); t=nil
    end
    if t and t.status=='COMPLETED' and now-t.changed>=P.DriftDelay and n:GetPos():DistToSqr(t.event.pos)>((t.event.arrival or 128)+64)^2 then
        d.persistentTask=nil; t=nil
        -- New assignment must have a fresh executor key, even when the target is unchanged.
        o.event={pos=copyPos(o.event.pos),time=now,pace=o.event.pace,arrival=o.event.arrival}
        d.lastActionKey=nil
    end
    if not t then t=begin(n,d,o,key,now) end
    o.event=t.event; o.persistentID=t.id
end
function P.Captured(n,d,id,epoch,now,point)
    local t=d.persistentTask
    if not t or t.group~=d.groupId or t.key~='OBJECTIVE:'..id or t.goalEpoch~=epoch then return end
    local pos=n:GetPos()
    if point and pos:DistToSqr(point.pos)<=point.radius^2 and math.abs(pos.z-point.pos.z)<=72 then
        update(n,d,t,P.Result(t,'NEAR',now,true,false))
    end
    P.Cancel(n,d,now,'FLAG_CAPTURED')
end
local function current(d)
    local t=d.persistentTask; local o=d.squadOrder
    if t and o and t.group==d.groupId and o.group==t.group and o.persistentID==t.id and o.event==t.event then return t end
end
local function near(n,t)
    return n:GetPos():DistToSqr(t.event.pos)<=(t.event.arrival or 128)^2
end
function P.Allow(n,d,o,now)
    if not P.Enabled() or not o.persistentID then return true end
    local t=current(d)
    if not t or P.Terminal(t) or P.Expired(t,now) then return false end
    if not d.issued and near(n,t) then
        update(n,d,t,P.Result(t,'NEAR',now,true,false)); return false
    end
    return P.Ready(t,now)
end
function P.Selected(n,d,now)
    if not P.Enabled() then P.Cancel(n,d,now,'DISABLED'); return end
    local t=d.persistentTask
    if t and (t.group~=d.groupId or P.Expired(t,now)) then P.Cancel(n,d,now,'EXPIRED_OR_GROUP_CHANGED'); return end
    t=current(d)
    if not t or P.Terminal(t) then return end
    if d.action=='REGROUP' and d.actionEvent==t.event and not d.stableContact and not IsValid(n:GetEnemy()) and n:GetNPCState()~=NPC_STATE_SCRIPT then
        update(n,d,t,P.Accept(t,now))
    elseif t.status~='RETRY_WAIT' then
        update(n,d,t,P.Suspend(t,now,'OTHER_ACTION'))
    end
end
function P.Issued(n,d,now)
    local t=current(d)
    if not P.Enabled() or not t or d.issuedAction~='REGROUP' or d.actionEvent~=t.event then return end
    d.issuedPersistentTask=t.id
    update(n,d,t,P.Issue(t,now))
end
function P.Outcome(n,d,result,now)
    local t=d.persistentTask
    if not P.Enabled() or not t or t.group~=d.groupId then return end
    if d.issued then
        if d.issuedPersistentTask~=t.id then return end
    elseif current(d)~=t or d.action~='REGROUP' or d.actionEvent~=t.event then return end
    local temporary=d.action~='REGROUP' or d.stableContact or IsValid(n:GetEnemy()) or n:GetNPCState()==NPC_STATE_SCRIPT
    update(n,d,t,P.Result(t,result,now,near(n,t),temporary))
    -- An alternative navigation endpoint is not proof of reaching the actual game target.
    if t.status=='RETRY_WAIT' or t.status=='SUSPENDED' then d.lastActionKey=nil end
end
function P.Pause(n,d,now)
    local t=d.persistentTask
    if t and not P.Terminal(t) and t.status~='RETRY_WAIT' then update(n,d,t,P.Suspend(t,now,'PAUSE')) end
end
function P.Snapshot(d)
    local t=d.persistentTask
    if not t or t.group~=d.groupId or not P.Enabled() then return end
    local p=t.event.pos
    return {id=t.id,kind=t.key,status=t.status,result=t.result,attempts=t.attempts,failures=t.failures,created=t.created,changed=t.changed,retryAt=t.retryAt,target={x=p.x,y=p.y,z=p.z}}
end
function P.Summary(g)
    local out={}
    for n in pairs(g.members) do
        local d=XR_AI.NPCs[n]; local t=d and d.persistentTask
        if IsValid(n) and n:Health()>0 and t and d.groupId==g.id and t.group==g.id then out[t.status]=(out[t.status] or 0)+1 end
    end
    return out
end
-- Disabling is immediate even when the simulation is paused. No client-supplied task data.
for _,name in ipairs({'xr_ai_persistent_tasks','xr_ai_enabled','xr_ai_control','xr_ai_groups','xr_ai_squad_tasks'}) do
    cvars.AddChangeCallback(name,function(_,_,v)
        if tonumber(v)==0 then
            for n,d in pairs(XR_AI.NPCs or {}) do P.Cancel(n,d,XR_AI.Now(),'DISABLED') end
        end
    end,'XR_AI.PersistentTasks.'..name)
end
