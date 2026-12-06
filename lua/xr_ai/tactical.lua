-- Game situation assessment only: no schedule, damage, movement or target changes.
local T={}; XR_AI.Tactical=T
local function clamp(v) return math.max(0,math.min(1,v or 0)) end
function T.Assess(i)
    local hp=clamp(i.health or 1)
    local pressure=clamp(0.35*clamp(i.danger)+0.25*clamp(i.stress)+0.20*clamp(i.damage)+0.20*clamp((i.visible or 0)/3))
    local readiness=clamp(0.40*hp+0.25*clamp(i.morale)+0.20*clamp(i.confidence)+0.15*(1-clamp(i.fatigue)))
    local state,reason='QUIET','NO_CONTACT'
    if i.contact then
        if hp<=0.30 or (pressure>=0.65 and readiness<0.45) then state,reason='STRAINED','LOW_READINESS'
        else state,reason='ENGAGED','CONTACT' end
    elseif i.remembered then state,reason='ALERT','RECENT_CONTACT'
    elseif i.heard or (i.allyAlert or 0)>=0.25 then state,reason='ALERT','SOUND_REPORT'
    elseif hp<0.60 or (i.fatigue or 0)>=0.65 then state,reason='RECOVERY','LOW_RESOURCES'
    elseif i.assigned then state,reason='TASK','SQUAD_ASSIGNMENT' end
    return {state=state,reason=reason,pressure=pressure,readiness=readiness,health=hp,visible=i.visible or 0,contact=not not i.contact,support=clamp(i.support)}
end
-- Immediate escalation; a short hold prevents transient contact loss from flickering.
function T.Stabilize(old,new,now)
    if old and old.state~=new.state and (old.state=='ENGAGED' or old.state=='STRAINED') and not new.contact and now-(old.lastContact or -math.huge)<1.5 then
        new.state=old.state; new.reason='CONTACT_HOLD'
    end
    new.since=old and old.state==new.state and old.since or now
    new.lastContact=new.contact and now or old and old.lastContact or nil
    return new
end
function T.Update(data,now)
    if not XR_AI.Config.Tactical:GetBool() then data.tactical=nil; return end
    local m,s=data.motivation or {},data.social or {}
    local order=XR_AI.SquadTasks.Order(data,now)
    local new=T.Assess({health=data.health,visible=data.visibleCount,contact=data.stableContact,remembered=data.memoryAge~=nil,heard=data.heard~=nil,allyAlert=data.allyContact and 1 or s.alert,support=s.support,danger=m.danger,stress=m.stress,damage=m.damageShock,morale=m.morale,confidence=m.confidence,fatigue=m.fatigue,assigned=order and order.duty~='WAIT'})
    local old=data.tactical
    data.tactical=T.Stabilize(old,new,now)
    if not old or old.state~=data.tactical.state then XR_AI.Event(data,'tactical: '..data.tactical.state..' ('..data.tactical.reason..')') end
end
