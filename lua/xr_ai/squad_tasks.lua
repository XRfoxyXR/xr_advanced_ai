-- Collective intent, separate from individual command role and specialization.
local T={}
XR_AI.SquadTasks=T
local C=XR_AI.Config
local serial=0
local function active(n,g)
    local d=XR_AI.NPCs[n]
    return IsValid(n) and n:Health()>0 and d and d.groupId==g.id
end
local function emit(g,kind,extra)
    if XR_AI.TelemetrySquad then XR_AI.TelemetrySquad(g,kind,extra) end
end
function T.Update(g,now)
    local leader=g.commander
    if not leader or not active(leader,g) then return end
    local members,contact,remembered,wounded,spread={},false,false,false,0
    local sound
    for n in pairs(g.members) do
        if active(n,g) then
            local d=XR_AI.NPCs[n]
            members[#members+1]=n
            contact=contact or not not d.stableContact
            remembered=remembered or d.state=='REMEMBERED'
            wounded=wounded or n:Health()/math.max(1,n:GetMaxHealth())<=0.8
            spread=math.max(spread,n:GetPos():DistToSqr(leader:GetPos()))
            local h=d.heard
            if h and now-h.time<=C.HearingDuration and h.kind~='step' and (not sound or h.time>sound.time) then sound=h end
        end
    end
    table.sort(members,function(a,b) return a:EntIndex()<b:EntIndex() end)
    local old=g.task
    local state,reason='IDLE','QUIET'
    if contact then state,reason='COMBAT','MEMBER_CONTACT'
    elseif remembered then state,reason='ALERT','MEMBER_MEMORY'
    elseif sound then state,reason='INVESTIGATE','MEMBER_SOUND'
    elseif wounded or g.summary.fatigue>0.45 then state,reason='RECOVERY','HEALTH_OR_FATIGUE'
    elseif spread>400^2 then state,reason='REGROUP','SPREAD' end
    -- Keep regroup active until closer; avoid oscillation at the threshold.
    if state=='IDLE' and spread>220^2 and ((old and old.state=='REGROUP' and old.reason=='SPREAD') or (XR_AI.PersistentTasks.Enabled() and g.persistentRally and g.persistentRally.leader==leader:EntIndex())) then state,reason='REGROUP','SPREAD' end
    local intent,playerLeader
    if XR_AI.PlayerCommand then intent,playerLeader=XR_AI.PlayerCommand.Intent(g.id) end
    if playerLeader then g.summary.playerCommand=XR_AI.PlayerCommand.Snapshot(g.id)
    elseif XR_AI.Observer then
        intent,playerLeader=XR_AI.Observer.Intent(g.id)
        g.summary.observerCommand=XR_AI.Observer.Snapshot(g.id)
    end
    if intent and not contact and not remembered then
        if intent.kind=='regroup' then state,reason='REGROUP','PLAYER_REGROUP'
        elseif intent.kind=='secure' then state,reason='REGROUP','PLAYER_SECURE'
        elseif intent.kind=='move' then state,reason='REGROUP','PLAYER_MOVE'
        elseif intent.kind=='hold' then state,reason='IDLE','PLAYER_HOLD'
        elseif intent.kind=='investigate' then state,reason='INVESTIGATE','PLAYER_INVESTIGATE'; sound={pos=intent.target,time=now,pace=intent.pace} end
    end
    -- Preserve an autonomous public game goal across temporary interruptions.
    local objective,goalEpoch
    local hasAuthority=intent or playerLeader or (XR_AI.PlayerCommand and XR_AI.PlayerCommand.Owner and XR_AI.PlayerCommand.Owner(g.id))
    if XR_AI.Sandbox then
        if hasAuthority then XR_AI.Sandbox.ClearGoal(g,'PLAYER_AUTHORITY')
        else
            local point,epoch=XR_AI.Sandbox.Goal(g,now)
            if XR_AI.Sandbox.UseGoal(state,reason,false,point) then
                objective,goalEpoch=point,epoch; state,reason='REGROUP','GAME_OBJECTIVE'
            end
        end
    end
    local persistent=XR_AI.PersistentTasks
    local temporary=not intent and not playerLeader and (state=='COMBAT' or state=='ALERT' or state=='INVESTIGATE' or state=='RECOVERY')
    local rallyAnchor
    if persistent.Enabled() and reason=='SPREAD' then rallyAnchor=persistent.Anchor(g,leader,now)
    elseif not temporary or not persistent.Enabled() then g.persistentRally=nil end
    local layoutMode=C.MoveLayout and C.MoveLayout:GetInt() or 0
    local layout
    if reason=='PLAYER_MOVE' and intent and intent.observer and intent.target and not intent.radius and layoutMode>0 and XR_AI.Formation and not (XR_AI.Scenarios and XR_AI.Scenarios.Active()) then
        local ids={}; for _,n in ipairs(members) do ids[#ids+1]=n:EntIndex() end
        local anchor=leader:GetPos()
        layout=XR_AI.Formation.Layout(g.moveLayout,intent.issued,layoutMode,ids,intent.target.x-anchor.x,intent.target.y-anchor.y)
    end
    local layoutChanged=g.moveLayout~=layout
    g.moveLayout=layout
    local changed=layoutChanged or not old or old.state~=state or old.leader~=leader:EntIndex() or old.reason~=reason or old.playerIssued~=(intent and intent.issued) or old.objective~=(objective and objective.id) or old.goalEpoch~=goalEpoch
    if changed then serial=serial+1 end
    local task={id=changed and serial or old.id,state=state,reason=reason,leader=leader:EntIndex(),since=changed and now or old.since}
    task.playerIssued=intent and intent.issued
    task.layout=layout and layout.mode or nil
    task.objective=objective and objective.id or nil
    task.goalEpoch=goalEpoch
    if objective then task.target={x=objective.pos.x,y=objective.pos.y,z=objective.pos.z} end
    local investigator
    if state=='INVESTIGATE' then
        local best=-math.huge
        for _,n in ipairs(members) do
            local d=XR_AI.NPCs[n]
            if d.specialization~='medic' and n:Health()/math.max(1,n:GetMaxHealth())>0.5 then
                local score=(d.specialization=='scout' and 2 or 0)+d.personality.curiosity-(n==leader and 0.5 or 0)-n:GetPos():Distance(sound.pos)/2000
                if score>best then investigator,best=n,score end
            end
        end
        if old and old.state==state and old.investigator and not changed then
            for _,n in ipairs(members) do
                if n:EntIndex()==old.investigator and XR_AI.NPCs[n].specialization~='medic' and n:Health()/math.max(1,n:GetMaxHealth())>0.5 then investigator=n; break end
            end
        end
        task.investigator=investigator and investigator:EntIndex() or nil
        task.soundTime=sound.time
        task.target={x=sound.pos.x,y=sound.pos.y,z=sound.pos.z}
    end
    g.task=task; g.summary.task=task
    if changed or (old and old.investigator~=task.investigator) then emit(g,'task_changed',{previous=old and old.state,task=task}) end
    for _,n in ipairs(members) do
        local d=XR_AI.NPCs[n]
        local duty='WAIT'
        local event
        if state=='COMBAT' then duty='NATIVE_COMBAT'
        elseif state=='ALERT' then duty='WATCH'
        elseif state=='RECOVERY' then duty=d.specialization=='medic' and 'MEDICAL_SUPPORT' or 'RECOVER'
        elseif state=='INVESTIGATE' then
            duty=n==investigator and 'INVESTIGATE' or 'WATCH'
            if n==investigator then
                event=sound
                if reason=='PLAYER_INVESTIGATE' then
                    local prev=d.squadOrder
                    if prev and prev.id==task.id and prev.event then event=prev.event end
                end
            end
        elseif objective then
            duty='REGROUP'
            local prev=d.squadOrder
            if prev and prev.id==task.id and prev.event then event=prev.event
            else
                local existing=d.persistentTask
                if existing and existing.group==g.id and existing.key=='OBJECTIVE:'..objective.id and existing.goalEpoch==goalEpoch then
                    event=existing.event
                else
                    -- Distinct slots within the public flag's game radius; Source still validates the endpoint.
                    local index=1
                    for j,member in ipairs(members) do if member==n then index=j; break end end
                    local angle=(index-1)*2*math.pi/math.max(1,#members)
                    local offset=#members>1 and math.min(128,objective.radius-96) or 0
                    local p=Vector(objective.pos.x,objective.pos.y,objective.pos.z)+Vector(math.cos(angle),math.sin(angle),0)*offset
                    event={pos=p,time=now,pace='walk',arrival=64}
                end
            end
        elseif state=='REGROUP' then
            local manual=(reason=='PLAYER_REGROUP' or reason=='PLAYER_MOVE' or reason=='PLAYER_SECURE') and IsValid(playerLeader)
            duty=(n==leader and not manual) and 'RALLY_ANCHOR' or 'REGROUP'
            if n~=leader or manual then
                local anchor=manual and ((intent and intent.observer and intent.target) or playerLeader:GetPos()) or rallyAnchor or leader:GetPos()
                -- Stable distinct slots, independent of NPC approach direction.
                local index=1
                for j,member in ipairs(members) do if member==n then index=j; break end end
                local ring=math.floor((index-1)/8)
                local angle=(index-1)%8*math.pi/4
                local slotRadius=144+ring*112
                if manual and intent.radius then slotRadius=math.min(slotRadius,math.max(24,intent.radius-64)) end
                local p=anchor+Vector(math.cos(angle),math.sin(angle),0)*slotRadius
                local slot=layout and layout.slots[n:EntIndex()]
                -- Explicit movement only; POI radius constraints keep their legacy slots.
                if slot and not intent.radius then p=anchor+Vector(slot.x,slot.y,0) end
                -- Reuse event identity while the anchor has not moved materially.
                local prev=d.squadOrder
                if prev and prev.id==task.id and prev.event and prev.event.pos:DistToSqr(p)<64^2 then
                    event=prev.event
                    if reason=='PLAYER_SECURE' and not d.issued and n:GetPos():DistToSqr(p)>(event.arrival or 128)^2 and d.lastActionKey=='REGROUP:'..tostring(event.time) then
                        d.lastActionKey=nil
                    end
                else event={pos=Vector(p.x,p.y,p.z),time=now,pace=manual and intent.pace or nil,arrival=(slot and not intent.radius and 48) or (manual and intent.radius and math.min(128,math.max(24,intent.radius-slotRadius-12)) or nil)} end
            end
        end
        if reason=='PLAYER_HOLD' then duty='WATCH' end
        local prev=d.squadOrder
        d.squadOrder={objective=objective and objective.id,goalEpoch=goalEpoch,layout=layout and layout.mode,secure=reason=='PLAYER_SECURE',playerRegroup=(reason=='PLAYER_REGROUP' or reason=='PLAYER_MOVE' or reason=='PLAYER_SECURE'),manual=reason=='PLAYER_INVESTIGATE',id=task.id,group=g.id,duty=duty,event=event,updated=now}
        local order=d.squadOrder
        order.leader=leader:EntIndex()
        if reason=='SPREAD' and order.duty=='REGROUP' and order.event then
            -- Preserve the legacy 220-unit automatic collection threshold for managed tasks.
            if rallyAnchor and order.event.arrival~=220 then
                order.event={pos=order.event.pos,time=order.event.time,pace=order.event.pace,arrival=220}
            elseif not rallyAnchor and order.event.arrival==220 then
                order.event={pos=order.event.pos,time=now,pace=order.event.pace}
            end
        end
        persistent.Sync(n,d,order,reason,temporary,now)
        if XR_AI.OnSquadOrderChanged then XR_AI.OnSquadOrderChanged(n,d,prev,d.squadOrder,now) end
        if not prev or prev.id~=task.id or prev.duty~=duty then
            emit(g,'assignment',{npc=n:EntIndex(),duty=duty,taskID=task.id,target=event and {x=event.pos.x,y=event.pos.y,z=event.pos.z}})
        end
    end
    if persistent.Enabled() then g.summary.taskProgress=persistent.Summary(g) end
end
function T.Order(d,now)
    if not C.Enabled:GetBool() or not C.Groups:GetBool() or not C.SquadTasks:GetBool() then return nil end
    local o=d.squadOrder
    if o and o.group==d.groupId and now-o.updated<=2.5 then return o end
end
function T.Snapshot(d)
    local o=T.Order(d,XR_AI.Now())
    if o then return {id=o.id,group=o.group,duty=o.duty,layout=o.layout,objective=o.objective} end
end
-- Orders only bias existing Utility AI; native combat and medicine retain priority.
function T.Apply(n,d,now,scores)
    local o=T.Order(d,now)
    if not o or d.stableContact or IsValid(n:GetEnemy()) then return nil end
    if o.duty=='NATIVE_COMBAT' then
        scores.INVESTIGATE=0; scores.SEARCH=0; scores.REST=0; scores.NATIVE=math.max(scores.NATIVE,75)
        return nil
    end
    if scores.HEAL>0 then return nil end
    if o.secure then
        scores.INVESTIGATE=0; scores.REST=0; scores.SEARCH=0
        if o.event and n:GetPos():DistToSqr(o.event.pos)>(o.event.arrival or 128)^2 then
            scores.REGROUP=math.max(scores.NATIVE+10,65)
        end
        return nil
    end
    if o.duty=='INVESTIGATE' and o.event and (o.manual or now-o.event.time<=C.HearingDuration) then
        scores.INVESTIGATE=math.max(scores.INVESTIGATE, math.floor(48+22*d.personality.discipline))
        return o.event
    elseif o.duty=='WATCH' or o.duty=='RECOVER' or o.duty=='MEDICAL_SUPPORT' or o.duty=='RALLY_ANCHOR' then
        scores.INVESTIGATE=math.floor(scores.INVESTIGATE*0.25)
    elseif o.duty=='REGROUP' and o.event then
        if not XR_AI.PersistentTasks.Allow(n,d,o,now) or n:GetPos():DistToSqr(o.event.pos)<=(o.event.arrival or (o.playerRegroup and 128 or 220))^2 then return nil end
        scores.REGROUP=o.objective and math.max(scores.NATIVE+15,70) or math.floor(40+25*d.personality.discipline)
        scores.INVESTIGATE=math.floor(scores.INVESTIGATE*0.2)
    end
end
