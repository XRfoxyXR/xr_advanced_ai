-- Source adapter for the bounded game-NPC policy.
local B={}; XR_AI.Combat=B
local P=include('xr_ai/combat_policy.lua'); B.Policy=P
local function condition(n,key)
    local v=COND and COND[key]; return type(v)=="number" and n.HasCondition and n:HasCondition(v) or false
end
local function schedules() return {COVER=SCHED_TAKE_COVER_FROM_ENEMY,RELOAD=SCHED_HIDE_AND_RELOAD or SCHED_RELOAD,ENGAGE=SCHED_RANGE_ATTACK1,APPROACH=SCHED_MOVE_TO_WEAPON_RANGE or SCHED_CHASE_ENEMY,REPOSITION=SCHED_BACK_AWAY_FROM_ENEMY} end
local function clip(n)
    local w=n:GetActiveWeapon(); if not IsValid(w) or not w.Clip1 then return nil end
    local c=w:Clip1(); if type(c)=='number' and c>=0 then return c end
end
local function space(n,d,now)
    local good,bad,boundary=0,0,0
    local mem=d.environment and d.environment.memory
    if mem then
        local p=n:GetPos()
        for _,r in pairs(mem) do
            if r.source=='local' and now>=r.time and now-r.time<=8 and r.pos:DistToSqr(p)<=384^2 and math.abs(r.pos.z-p.z)<=64 then
                if r.walkable then good=good+1 else bad=bad+1 end
                if r.obstacle then boundary=boundary+1 end
            end
        end
    end
    return P.Space(good,bad,boundary)
end
local function learning(d) return XR_AI.Config.Agent:GetBool() and XR_AI.Config.AgentLearning:GetBool() and (d.skills and d.skills.difficulty or 0)>=4 end
local function review(n,d,b,cancelled)
    local valid=IsValid(n); local enemy=valid and IsValid(b.enemy) and XR_AI.IsHostile(n,b.enemy)
    local same=enemy and n:GetEnemy()==b.enemy
    local seen=same and d.target==b.enemy and d.visible
    local c=valid and n:GetActiveWeapon()==b.weapon and clip(n) or nil
    local result,reward=P.Review({action=b.action,cancelled=cancelled,dead=not valid or n:Health()<=0,matched=b.matched,health=valid and n:Health()/math.max(n:GetMaxHealth(),1) or 0,startHealth=b.startHealth,occluded=same and not n:Visible(b.enemy),moved=valid and n:GetPos():DistToSqr(b.startPos)>32^2,clip=c,startClip=b.startClip,distance=seen and n:GetPos():Distance(b.enemy:GetPos()) or nil,startDistance=b.startDistance})
    P.Record(b,b.action,result,reward*(d.skills and d.skills.learning or 1),learning(d)); b.result=result
    if result=='OCCLUDED_AFTER_MOVE' and b.plan and b.plan.steps[2]=='RELOAD' then b.followEnemy=b.enemy; b.followUntil=XR_AI.Now()+6 end
    if b.action=='RELOAD' or cancelled then b.followEnemy=nil; b.followUntil=nil end
    if XR_AI.TelemetryCombat then XR_AI.TelemetryCombat(n,d,"review",b.action,result,reward) end
    if XR_AI.CombatBenchmark then XR_AI.CombatBenchmark.Record(n,"review",b.action,result) end
    XR_AI.Event(d,'combat: '..b.action..' '..result)
end
function B.Stop(n,d,clear,cancelled)
    local b=d.combat; if not b then return end
    if cancelled~=false then b.followEnemy=nil; b.followUntil=nil end
    if not b.active then return end
    review(n,d,b,cancelled~=false)
    if clear and IsValid(n) and n:IsCurrentSchedule(b.schedule) and n:GetNPCState()~=NPC_STATE_SCRIPT and n:GetNPCState()~=NPC_STATE_DEAD then n:ClearSchedule() end
    b.active=nil; b.schedule=nil; b.enemy=nil; b.untilTime=nil; b.startPos=nil; b.weapon=nil
end
function B.Offer(n,d,now,scores)
    local b=d.combat or {}; d.combat=b
    for _,a in ipairs(P.actions) do scores[a]=0 end
    if not b.active and not d.visible then
        if b.followUntil and now>=b.followUntil then b.followEnemy=nil; b.followUntil=nil end
        b.reason="COMBAT_NO_CONTACT"; b.goal="NATIVE"; b.plan=nil; b.candidates=nil; return
    end
    local enemy=n:GetEnemy(); local level=d.skills and d.skills.difficulty or 2
    local enabled=d.benchmarkCombat~=false and XR_AI.Config.Combat:GetBool() and XR_AI.Config.Control:GetBool() and XR_AI.Config.Enabled:GetBool() and not XR_AI.IsPaused()
    local scripted=n:GetNPCState()==NPC_STATE_SCRIPT or n:GetNPCState()==NPC_STATE_DEAD
    local same=IsValid(enemy) and enemy==d.target and XR_AI.IsHostile(n,enemy)
    local supported=d.classID=='combine_soldier' or d.classID=='combine_elite' or d.classID=='combine_prison_guard' or d.classID=='rebel' or d.classID=='rebel_medic' or d.classID=='metropolice'
    local available={}; for a,v in pairs(schedules()) do available[a]=type(v)=='number' end
    local t,m,s=d.tactical or {},d.motivation or {},d.social or {}
    if b.followUntil and (now>=b.followUntil or enemy~=b.followEnemy or not enabled or scripted) then b.followEnemy=nil; b.followUntil=nil end
    local c=clip(n); local weapon=n:GetActiveWeapon(); local armed=IsValid(weapon); local distance=same and n:GetPos():Distance(enemy:GetPos()) or nil
    if b.active then
        local match=n:IsCurrentSchedule(b.schedule); b.matched=b.matched or match
        local enginePriority=condition(n,"HEAR_DANGER") or condition(n,"NEW_ENEMY")
        local invalid=enginePriority or not enabled or level<3 or scripted or not supported or not IsValid(b.enemy) or enemy~=b.enemy or not XR_AI.IsHostile(n,b.enemy)
        local urgent=b.action~='COVER' and d.health<=.22+.14*(d.personality.survival or .5)
        if invalid or urgent then B.Stop(n,d,not enginePriority,true)
        elseif now>=b.untilTime or (now-b.started>.45 and not match) or (not same and b.action~='COVER' and b.action~='RELOAD') then B.Stop(n,d,false,false) end
    end
    local blocked={}; for a,v in pairs(schedules()) do blocked[a]=now<((b.cooldowns or {})[a] or 0) or n:IsCurrentSchedule(v) end
    local peerApproaching=false
    if level>=5 and XR_AI.Config.Groups:GetBool() then
        local checked=0
        for other in pairs(XR_AI.GroupMembers(d)) do
            if checked>=8 then break end; checked=checked+1
            local od=XR_AI.NPCs[other]
            if other~=n and IsValid(other) and od and od.combat and od.combat.active and od.combat.action=='APPROACH' and n:GetPos():DistToSqr(other:GetPos())<=XR_AI.Config.GroupRadius^2 and n:Visible(other) then peerApproaching=true; break end
        end
    end
    local empty=armed and (c==0 or condition(n,'NO_PRIMARY_AMMO'))
    local lowAmmo=armed and condition(n,'LOW_PRIMARY_AMMO')
    local enginePriority=condition(n,'HEAR_DANGER') or condition(n,'NEW_ENEMY')
    local spatial=level>=5 and space(n,d,now) or nil
    b.space=spatial
    local ranked=P.Rank({space=spatial,enabled=enabled,visible=d.visible,sameEnemy=same,scripted=scripted,supported=supported,level=level,health=d.health,survival=d.personality.survival,aggression=d.personality.aggression,damage=m.damageShock or 0,pressure=t.pressure or m.danger or 0,support=s.support,readiness=t.readiness,empty=empty,lowAmmo=lowAmmo,followReload=b.followUntil~=nil,enginePriority=enginePriority,training=d.skills and d.skills.training,role=d.specialization,peerApproaching=peerApproaching,reposition=available.REPOSITION,tooClose=condition(n,"TOO_CLOSE_TO_ATTACK"),reload=armed and available.RELOAD,engage=armed and available.ENGAGE and condition(n,"CAN_RANGE_ATTACK1"),approach=armed and available.APPROACH and condition(n,"TOO_FAR_TO_ATTACK"),inRange=distance and not condition(n,"TOO_FAR_TO_ATTACK"),available=available,blocked=blocked,learning=learning(d),bias=b.bias,evidence=b.evidence})
    for _,a in ipairs(P.actions) do scores[a]=ranked[a] end
    if b.active then for _,a in ipairs(P.actions) do scores[a]=a==b.action and 170 or 0 end end
    b.candidates=ranked
    local chosen=P.Select(ranked); b.reason=P.Reason(chosen,d.health,level,d.personality.survival); b.goal=b.active and b.action or chosen
    if b.active then b.reason=b.selectedReason else b.plan=P.Plan(chosen,empty,lowAmmo) end
end
function B.IsAction(a) return a=='COVER' or a=='RELOAD' or a=='ENGAGE' or a=='APPROACH' or a=='REPOSITION' end
function B.Execute(n,d,now)
    local b=d.combat; local a=d.action
    if b and b.active and b.action==a then d.execution='COMBAT_RUNNING'; return end
    if not b or not XR_AI.Config.Combat:GetBool() or not XR_AI.Config.Enabled:GetBool() or not XR_AI.Config.Control:GetBool() or XR_AI.IsPaused() or d.benchmarkCombat==false or not d.visible or not IsValid(d.target) or n:GetEnemy()~=d.target or not XR_AI.IsHostile(n,d.target) or n:GetNPCState()==NPC_STATE_SCRIPT or n:GetNPCState()==NPC_STATE_DEAD or condition(n,'HEAR_DANGER') or condition(n,'NEW_ENEMY') then d.execution='ENGINE'; return end
    local schedule=schedules()[a]; if type(schedule)~='number' or n:IsCurrentSchedule(schedule) then d.execution='ENGINE'; return end
    b.cooldowns=b.cooldowns or {}; if now<(b.cooldowns[a] or 0) then d.execution='ENGINE'; return end
    if b.active then B.Stop(n,d,true,true) end
    b.plan=P.Plan(a,clip(n)==0 or condition(n,'NO_PRIMARY_AMMO'),condition(n,'LOW_PRIMARY_AMMO'))
    b.action=a; b.selectedReason=d.reason; b.schedule=schedule; b.enemy=d.target; b.started=now; b.untilTime=now+(a=='COVER' and 3 or 2); b.cooldowns[a]=now+(a=='COVER' and 8 or 5)
    b.startHealth=d.health; b.startPos=n:GetPos(); b.weapon=n:GetActiveWeapon(); b.startClip=clip(n); b.startDistance=n:GetPos():Distance(d.target:GetPos()); b.matched=false
    n:SetSchedule(schedule); b.active=true; b.result='REQUESTED'; d.execution='COMBAT_REQUESTED'
    if XR_AI.TelemetryCombat then XR_AI.TelemetryCombat(n,d,'request',a,b.selectedReason) end
    if XR_AI.CombatBenchmark then XR_AI.CombatBenchmark.Record(n,'request',a,b.selectedReason) end
    XR_AI.Event(d,'combat: '..a..' requested')
end
function B.Snapshot(d)
    local b=d.combat; if not b then return end
    return {reason=b.reason,goal=b.goal,action=b.action,active=not not b.active,result=b.result,counts=b.counts,bias=b.bias,history=b.history,candidates=b.candidates,plan=b.plan,evidence=b.evidence,followReload=b.followUntil~=nil,space=b.space}
end
cvars.AddChangeCallback('xr_ai_combat',function(_,_,v)
    if tonumber(v)==0 then for n,d in pairs(XR_AI.NPCs or {}) do B.Stop(n,d,true); if d.combat then d.combat.followEnemy=nil; d.combat.followUntil=nil end end end
end,'XR_AI.Combat')
