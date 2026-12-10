-- Bounded game AI policy; Source performs its own cover schedule.
local B={}; XR_AI.Combat=B
function B.Choose(i)
    if not i.enabled or not i.visible or not i.sameEnemy or i.scripted or not i.supported then return 'NATIVE','COMBAT_UNAVAILABLE' end
    if i.level<3 then return 'NATIVE','COMBAT_BASIC' end
    if i.active then return 'COVER','COMBAT_HOLD' end
    if i.cooldown then return 'NATIVE','COMBAT_COOLDOWN' end
    local threshold=0.22+0.14*i.survival+0.04*(math.min(i.level,5)-3)
    if i.health<=threshold then return 'COVER','COMBAT_LOW_HEALTH' end
    if i.level>=4 and i.health<0.7 and i.damage>=0.35 and i.pressure>=0.45 then return 'COVER','COMBAT_PRESSURE' end
    return 'NATIVE','COMBAT_ENGINE'
end
function B.Stop(n,d,clear)
    local b=d.combat
    if not b or not b.active then return end
    if clear and IsValid(n) and n:IsCurrentSchedule(b.schedule) and n:GetNPCState()~=NPC_STATE_SCRIPT then n:ClearSchedule() end
    b.active=nil; b.schedule=nil; b.enemy=nil; b.untilTime=nil
end
function B.Offer(n,d,now,scores)
    local b=d.combat or {}; d.combat=b
    local enemy=n:GetEnemy()
    local enabled=XR_AI.Config.Combat:GetBool() and XR_AI.Config.Control:GetBool() and XR_AI.Config.Enabled:GetBool() and not XR_AI.IsPaused()
    local scripted=n:GetNPCState()==NPC_STATE_SCRIPT or n:GetNPCState()==NPC_STATE_DEAD
    local same=IsValid(enemy) and enemy==d.target and XR_AI.IsHostile(n,enemy)
    local supported=type(SCHED_TAKE_COVER_FROM_ENEMY)=='number'
    if b.active and (not enabled or (d.skills and d.skills.difficulty<3) or scripted or not same or enemy~=b.enemy or now>=b.untilTime or not n:IsCurrentSchedule(b.schedule)) then
        B.Stop(n,d,not enabled); b.result='RELEASED'
    end
    local t,m=d.tactical or {},d.motivation or {}
    local action,reason=B.Choose({enabled=enabled,visible=d.visible,sameEnemy=same,scripted=scripted,supported=supported,level=d.skills and d.skills.difficulty or 2,active=b.active,cooldown=now<(b.nextTry or 0),survival=d.personality.survival or .5,health=d.health,damage=m.damageShock or 0,pressure=t.pressure or 0})
    b.reason=reason
    scores.COVER=action=='COVER' and 115 or 0
end
function B.Execute(n,d,now)
    local b=d.combat
    if not b or not IsValid(d.target) or n:GetEnemy()~=d.target or n:GetNPCState()==NPC_STATE_SCRIPT or n:GetNPCState()==NPC_STATE_DEAD then B.Stop(n,d,false); d.execution='ENGINE'; return end
    if b.active then d.execution='COMBAT_RUNNING'; return end
    if now<(b.nextTry or 0) or type(SCHED_TAKE_COVER_FROM_ENEMY)~='number' then d.execution='ENGINE'; return end
    b.nextTry=now+8; b.untilTime=now+3; b.schedule=SCHED_TAKE_COVER_FROM_ENEMY; b.enemy=d.target
    n:SetSchedule(b.schedule)
    b.active=true; b.selectedReason=b.reason; b.result='REQUESTED'; d.execution='COMBAT_REQUESTED'
    XR_AI.Event(d,'combat: cover requested ('..b.reason..')')
end
function B.Snapshot(d)
    local b=d.combat; if not b then return end
    return {reason=b.reason,active=not not b.active,result=b.result,nextTry=b.nextTry}
end
cvars.AddChangeCallback('xr_ai_combat',function(_,_,v)
    if tonumber(v)==0 then for n,d in pairs(XR_AI.NPCs or {}) do B.Stop(n,d,true) end end
end,'XR_AI.Combat')
