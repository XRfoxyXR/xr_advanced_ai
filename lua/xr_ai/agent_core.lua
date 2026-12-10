-- Engine-independent, bounded per-agent state. All input is explicit.
local A={HistoryLimit=12}
local goals={NATIVE='ENGINE',COVER='COMBAT_COVER',RELOAD='COMBAT_RELOAD',ENGAGE='COMBAT_ENGAGE',APPROACH='COMBAT_APPROACH',REPOSITION='COMBAT_REPOSITION',SEARCH='SEARCH_MEMORY',INVESTIGATE='CHECK_EVENT',REGROUP='FOLLOW_ORDER',HEAL='HELP_ALLY',REST='RECOVER',EXPLORE='EXPLORE_AREA'}
local learned={SEARCH=true,INVESTIGATE=true,EXPLORE=true}
local rewards={EXPLORE_DONE=1,EXPLORE_FAILED=-1,ARRIVED=1,NEAR=1,NO_GROUND=-1,BLOCKED=-1,STEEP=-1,STUCK=-1,TIMEOUT=-1}
function A.New() return {experience={},history={},revision=0} end
function A.Record(a,action,result,now,learn,revision)
    if not action or not result then return end
    local h=a.history; h[#h+1]={action=action,result=result,time=now}
    if #h>A.HistoryLimit then table.remove(h,1) end
    if a.plan and a.plan.action==action and (revision==nil or revision==a.plan.revision) then a.plan.result=result end
    if learn==false or not learned[action] or rewards[result]==nil then return end
    if action=='EXPLORE' and result~='EXPLORE_DONE' and result~='EXPLORE_FAILED' then return end
    if action~='EXPLORE' and (result=='EXPLORE_DONE' or result=='EXPLORE_FAILED') then return end
    local e=a.experience[action] or {count=0,value=0}
    e.count=math.min(10000,e.count+1)
    e.value=math.max(-1,math.min(1,e.value*.8+rewards[result]*.2))
    a.experience[action]=e
end
function A.Adjust(a,scores,eligible,scale)
    if not eligible then return end
    for action in pairs(learned) do
        local e=a.experience[action]
        if action~='EXPLORE' and e and e.count>=2 and (scores[action] or 0)>0 then
            scores[action]=math.max(1,math.floor(scores[action]+e.value*math.max(0,math.min(1,scale or 0))*8+.5))
        end
    end
end
function A.Plan(a,action,reason,key,now)
    action=action or 'NATIVE'; key=key or ''
    local p=a.plan
    if not p or p.action~=action or p.key~=key or p.reason~=reason then
        a.revision=a.revision+1
        p={action=action,goal=reason=='GAME_OBJECTIVE' and 'GAME_OBJECTIVE' or goals[action] or 'ENGINE',key=key,reason=reason or 'IDLE',since=now,revision=a.revision,phase='SELECTED'}
        a.plan=p
    end
    return p
end
function A.Progress(a,execution,controlled)
    local p=a.plan; if not p then return end
    p.execution=execution or 'UNKNOWN'
    if not controlled then p.phase='OBSERVE'
    elseif execution=='COMBAT_REQUESTED' or execution=='COMBAT_RUNNING' or execution=='ISSUED' or execution=='RUNNING' or execution=='MEDICAL_APPROACH' or execution=='MEDICAL_TREATING' then p.phase='EXECUTE'; p.result=nil
    elseif p.action=='EXPLORE' and (execution=='EXPLORATION_OBSERVE' or execution=='ARRIVED' or execution=='NEAR') then p.phase='OBSERVE_AREA'
    elseif p.result=='ARRIVED' or p.result=='NEAR' or (p.action=='HEAL' and execution=='MEDICAL_DONE') then p.phase='COMPLETE'
    elseif execution=='NATIVE' or execution=='ENGINE' or execution=='REST_NATIVE' then p.phase='DELEGATED'
    elseif execution=='NO_GROUND' or execution=='BLOCKED' or execution=='STEEP' or execution=='STUCK' or execution=='TIMEOUT' or execution=='NAV_BACKOFF' then p.phase='REVIEW'
    elseif execution=='INTERRUPTED' or execution=='RETARGETED' then p.phase='REVIEW'
    else p.phase='SELECTED' end
end
return A
