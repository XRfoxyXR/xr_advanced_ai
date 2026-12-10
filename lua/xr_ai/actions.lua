local C=XR_AI.Config
local function release(npc,data)
    if data.issued and IsValid(npc) and npc:IsCurrentSchedule(data.issued) then npc:ClearSchedule() end
    data.issued=nil
    data.issuedAction=nil
    data.issuedReason=nil
    data.issuedPlanRevision=nil
    data.issuedPersistentTask=nil
    data.destination=nil
    data.actionDistance=nil
    data.arrivalRadius=nil
    data.requestedPosition=nil
    data.progressPosition=nil
    data.progressTime=nil
    data.moveDeadline=nil
    data.bestDistance=nil
    data.issuedKey=nil
end
local function outcome(npc,data,result)
    data.outcomes=data.outcomes or {}
    data.outcomes[result]=(data.outcomes[result] or 0)+1
    data.lastOutcome=result
    if XR_AI.PersistentTasks then XR_AI.PersistentTasks.Outcome(npc,data,result,XR_AI.Now()) end
    if (data.issuedAction or data.action)=="EXPLORE" then XR_AI.Exploration.Outcome(npc,data,result,XR_AI.Now()) end
    if XR_AI.Agent then XR_AI.Agent.Outcome(data,data.issuedAction or data.action,result,XR_AI.Now()) end
end
local function report(npc,data,result,detail)
    if XR_AI.TelemetryMovement then XR_AI.TelemetryMovement(npc,data,result,detail) end
end
local function block(data,now,pos)
    if not pos then return end
    data.navFailures=data.navFailures or {}
    data.navFailures[data.issuedAction or data.action]={pos=pos,untilTime=now+8}
end
local function radius(data)
    return data.arrivalRadius or (data.issuedAction=="REGROUP" and 128 or C.ArrivalRadius)
end
local function finish(npc,data,result)
    local pos=data.destination
    if result~="ARRIVED" then XR_AI.PositionReservation.Clear(data) end
    if result=="TIMEOUT" or result=="STUCK" or result=="INTERRUPTED" then block(data,XR_AI.Now(),data.requestedPosition or pos) end
    report(npc,data,result,{destination=pos and {x=pos.x,y=pos.y,z=pos.z},distance=data.actionDistance,elapsed=data.started and XR_AI.Now()-data.started})
    if result=="TIMEOUT" or result=="STUCK" or result=="INTERRUPTED" then data.lastActionKey=nil end
    outcome(npc,data,result)
    release(npc,data)
    data.execution=result
    XR_AI.Event(data,"movement: "..result)
end
function XR_AI.OnSquadOrderChanged(npc,data,previous,current,now)
    if not previous or not previous.event then return end
    local changed=not current or not current.event or current.id~=previous.id or current.duty~=previous.duty or current.event.pos:DistToSqr(previous.event.pos)>64^2
    if not changed then return end
    XR_AI.PositionReservation.Clear(data)
    local action=previous.duty
    if action~="REGROUP" and action~="INVESTIGATE" then return end
    if data.navFailures then data.navFailures[action]=nil end
    if data.issuedAction==action and data.requestedPosition and data.requestedPosition:DistToSqr(previous.event.pos)<=64^2 then
        data.actionDistance=npc:GetPos():Distance(data.destination)
        finish(npc,data,"RETARGETED")
    end
    data.lastActionKey=nil; data.nextAction=now
end
function XR_AI.Execute(npc,data,now)
    local disabled=GetConVar("ai_disabled")
    if not C.Control:GetBool() or (disabled and disabled:GetBool()) then
        XR_AI.Combat.Stop(npc,data,true)
        XR_AI.Medical.Cancel(npc,data,"OFF")
        release(npc,data)
        XR_AI.PositionReservation.Clear(data)
        data.execution="OFF"
        return
    end
    -- Retarget before testing arrival: never report success for a superseded destination.
    if data.issued and data.actionEvent and data.action==data.issuedAction then
        local e=data.actionEvent
        local key=data.action..":"..tostring(e.time)
        if key~=data.issuedKey and (e.pos:DistToSqr(data.requestedPosition)>32^2 or data.action=="REGROUP" or (data.action=="INVESTIGATE" and data.reason~="ALLY_CONTACT")) then
            data.actionDistance=npc:GetPos():Distance(data.destination)
            finish(npc,data,"RETARGETED")
            data.lastActionKey=nil; data.nextAction=now
        end
    end
    if data.issued and data.destination and not IsValid(npc:GetEnemy()) then
        data.actionDistance=npc:GetPos():Distance(data.destination)
        if data.actionDistance<=radius(data) then finish(npc,data,"ARRIVED"); return end
    end
    if data.action=="HEAL" then
        XR_AI.Combat.Stop(npc,data,true)
        if data.issued then finish(npc,data,"INTERRUPTED") end
        XR_AI.Medical.Execute(npc,data,now)
        return
    end
    if data.medical and data.medical.patient then XR_AI.Medical.Cancel(npc,data,"ACTION_CHANGED") end
    if XR_AI.Combat.IsAction(data.action) then
        if data.issued then finish(npc,data,"INTERRUPTED") end
        XR_AI.Combat.Execute(npc,data,now)
        return
    end
    if data.combat and data.combat.active then XR_AI.Combat.Stop(npc,data,true) end
    if data.action=="NATIVE" or IsValid(npc:GetEnemy()) or npc:GetNPCState()==NPC_STATE_SCRIPT or npc:GetNPCState()==NPC_STATE_DEAD then
        if data.issued then finish(npc,data,"INTERRUPTED") end
        data.execution=data.action=="NATIVE" and "NATIVE" or "ENGINE"
        return
    end
    if data.action=="EXPLORE" and data.actionEvent and data.actionEvent.phase=="OBSERVE" then
        if data.issued then finish(npc,data,"INTERRUPTED") end
        data.execution="EXPLORATION_OBSERVE"; return
    end
    if data.action=="REST" then
        if data.issued then finish(npc,data,"INTERRUPTED") end
        data.execution="REST_NATIVE"
        return
    end
    if data.issued then
        if data.issuedAction~=data.action then finish(npc,data,"INTERRUPTED"); return end
        data.actionDistance=math.sqrt(npc:GetPos():DistToSqr(data.destination))
        if data.actionDistance <= radius(data) then finish(npc,data,"ARRIVED"); return end
        if data.actionDistance < (data.bestDistance or math.huge)-24 then
            data.bestDistance=data.actionDistance
            data.moveDeadline=math.min(data.started+180, math.max(data.moveDeadline or now, now+12))
        end
        if now>(data.moveDeadline or data.started+C.ActionTimeout) then finish(npc,data,"TIMEOUT"); return end
        if not npc:IsCurrentSchedule(data.issued) then finish(npc,data,"INTERRUPTED"); return end
        if npc:GetPos():DistToSqr(data.progressPosition)>24^2 then
            data.progressPosition=npc:GetPos(); data.progressTime=now
        elseif now-data.progressTime>4 then finish(npc,data,"STUCK"); return end
        if data.issuedAction~=data.action then finish(npc,data,"INTERRUPTED"); return end
        data.execution="RUNNING"
        return
    end
    local event=data.actionEvent
    if not event then return end
    local key=data.action..":"..tostring(event.time)
    if data.lastActionKey==key then return end
    if now<(data.nextAction or 0) then return end
    local pos=event.pos
    local failure=data.navFailures and data.navFailures[data.action]
    if failure and now<failure.untilTime and pos:DistToSqr(failure.pos)<128^2 then
        data.execution="NAV_BACKOFF"; return
    end
    local destination,diag=XR_AI.FindGround(npc,pos,data,now)
    XR_AI.Environment.Navigation(data,diag,now)
    data.lastActionKey=key
    data.nextAction=now+C.ActionCooldown
    if not destination then
        XR_AI.PositionReservation.Clear(data)
        data.execution=diag.result; outcome(npc,data,diag.result); block(data,now,pos)
        data.lastActionKey=nil; report(npc,data,diag.result,diag); return
    end
    XR_AI.PositionReservation.Commit(data,destination,now)
    if npc:GetPos():DistToSqr(destination)<(event.arrival or (data.action=="REGROUP" and 128 or C.ArrivalRadius))^2 then
        data.execution="NEAR"; outcome(npc,data,"NEAR"); report(npc,data,"NEAR",diag); return
    end
    npc:SetLastPosition(destination)
    local run=event.pace=='run' or (event.pace=='auto' and npc:GetPos():DistToSqr(destination)>600^2)
    local schedule=run and SCHED_FORCED_GO_RUN or SCHED_FORCED_GO
    npc:SetSchedule(schedule)
    data.issued=schedule
    diag.pace=event.pace or 'walk'; diag.schedule=schedule; diag.running=run
    data.issuedAction=data.action
    data.issuedReason=data.reason
    data.issuedPlanRevision=data.agent and data.agent.plan and data.agent.plan.revision
    data.arrivalRadius=event.arrival
    data.destination=destination
    data.requestedPosition=pos
    data.progressPosition=npc:GetPos(); data.progressTime=now
    XR_AI.PersistentTasks.Issued(npc,data,now)
    report(npc,data,"ISSUED",diag)
    data.started=now
    data.issuedKey=key
    data.bestDistance=npc:GetPos():Distance(destination)
    data.moveDeadline=now+math.Clamp(data.bestDistance/(run and 100 or 55)+8,12,120)
    data.execution="ISSUED"
    XR_AI.Event(data,"schedule requested: "..data.action)
end
local function releaseAll()
    for npc,data in pairs(XR_AI.NPCs or {}) do
        XR_AI.Combat.Stop(npc,data,true)
        XR_AI.Medical.Cancel(npc,data,"OFF")
        if XR_AI.IsPaused() then XR_AI.PersistentTasks.Pause(npc,data,XR_AI.Now()) end
        release(npc,data)
        XR_AI.PositionReservation.Clear(data)
        data.execution="OFF"
    end
end
cvars.AddChangeCallback("ai_disabled",function(_,_,v) if tonumber(v)~=0 then releaseAll(); for _,d in pairs(XR_AI.NPCs or {}) do d.lastActionKey=nil end end end,"XR_AI.PauseActions")
cvars.AddChangeCallback("xr_ai_control",function(_,_,v) if tonumber(v)==0 then releaseAll() end end,"XR_AI.Control")
cvars.AddChangeCallback("xr_ai_enabled",function(_,_,v) if tonumber(v)==0 then releaseAll() end end,"XR_AI.Enabled")
