-- Scores are dimensionless preferences, not probabilities.
function XR_AI.Evaluate(npc, data, now)
    local p = data.personality
    local scores = {NATIVE=20, SEARCH=0, INVESTIGATE=0}
    local newest
    for _, record in pairs(data.memory) do
        if not newest or record.time > newest.time then newest=record end
    end
    local heard = data.heard
    if data.stableContact then
        scores.NATIVE=100
    else
        if newest and now-newest.time < (data.skills and data.skills.memoryDuration or XR_AI.Config.MemoryDuration) then
            scores.SEARCH=math.floor(45+20*p.aggression+10*p.courage)
        end
        if heard and now-heard.time < XR_AI.Config.HearingDuration then
            scores.INVESTIGATE=math.floor(15+35*p.curiosity+0.5*(data.soundPriority or 0))
        end
    end
    -- Internal state modulates voluntary exploration only. Source retains combat.
    local m=data.motivation
    scores.REST=0
    if m and not data.stableContact then
        local factor=math.Clamp(1-m.safety*0.8-m.fatigue*0.25,0,1)
        scores.SEARCH=math.floor(scores.SEARCH*factor)
        scores.INVESTIGATE=math.floor(scores.INVESTIGATE*factor)
        scores.NATIVE=math.floor(20+50*m.safety)
        scores.INVESTIGATE=math.floor(scores.INVESTIGATE*(0.5+0.5*m.interest))
        -- Rest only in quiet conditions; Source remains free to act.
        if not newest and not heard and not IsValid(npc:GetEnemy()) and m.danger<0.2 and m.restNeed>0.25 then
            scores.REST=math.floor(25+65*m.restNeed)
        end
    end
    scores.HEAL=XR_AI.Medical.Score(npc,data,now)
    scores.REGROUP=0
    local shared=XR_AI.SquadTasks.Apply(npc,data,now,scores)
    -- A reported contact is a game investigation goal, not a visible enemy.
    local report=data.allyContact
    local order=XR_AI.SquadTasks.Order(data,now)
    local useReport=report and not (order and (order.manual or order.secure or order.playerRegroup)) and not data.stableContact and not IsValid(npc:GetEnemy()) and scores.HEAL==0
    data.contactResponse=not report and 'NO_REPORT' or data.stableContact and 'PERSONAL_CONTACT' or IsValid(npc:GetEnemy()) and 'ENGINE_ENEMY' or scores.HEAL~=0 and 'MEDICAL_PRIORITY' or not useReport and 'MANUAL_ORDER' or 'ELIGIBLE'
    if useReport then
        scores.SEARCH=0; scores.REST=0; scores.REGROUP=0
        scores.INVESTIGATE=math.max(scores.NATIVE+15,80)
        shared=report
    end
    if data.navFailures then
        local candidates={SEARCH=newest,INVESTIGATE=shared or heard,REGROUP=(XR_AI.SquadTasks.Order(data,now) or {}).event}
        for action,f in pairs(data.navFailures) do
            if now>=f.untilTime then data.navFailures[action]=nil
            elseif candidates[action] and candidates[action].pos:DistToSqr(f.pos)<128^2 then scores[action]=0 end
        end
    end
    local exploration=XR_AI.Exploration.Offer(npc,data,now,order,scores,report)
    XR_AI.Agent.BeforeSelection(data,scores,order,report)
    XR_AI.Combat.Offer(npc,data,now,scores)
    local action,score="NATIVE",scores.NATIVE
    for _, key in ipairs({"SEARCH","INVESTIGATE","REST","REGROUP","HEAL","EXPLORE","COVER","RELOAD","ENGAGE","APPROACH","REPOSITION"}) do
        if scores[key]>score then action,score=key,scores[key] end
    end
    local old=data.action
    if old and old~=action and not data.stableContact and (scores[old] or 0)>0 and action~="HEAL" then
        if now-(data.decisionTime or 0)<XR_AI.Config.DecisionHold or score-scores[old]<XR_AI.Config.SwitchMargin then
            action,score=old,scores[old]
        end
    end
    if old~=action then data.decisionTime=now end
    data.action, data.score, data.scores=action,score,scores
    data.reason=XR_AI.Combat.IsAction(action) and (data.combat.active and data.combat.selectedReason or data.combat.reason) or action=="EXPLORE" and "EXPLORE" or action=="REGROUP" and (order and order.objective and "GAME_OBJECTIVE" or "SQUAD") or action=="INVESTIGATE" and shared and (shared==report and "ALLY_CONTACT" or "SQUAD_SOUND") or action=="HEAL" and "MEDICAL" or action=="REST" and "FATIGUE" or action=="SEARCH" and "MEMORY" or action=="INVESTIGATE" and "SOUND" or data.visible and "CONTACT" or (m and m.safety>0.4 and "CAUTION" or "IDLE")
    if useReport then data.contactResponse=action=="INVESTIGATE" and shared==report and "SELECTED" or "OTHER_ACTION" end
    data.actionEvent=action=="EXPLORE" and exploration or action=="SEARCH" and newest or action=="INVESTIGATE" and (shared or heard) or action=="REGROUP" and (XR_AI.SquadTasks.Order(data,now) or {}).event or nil
    if old~=action then XR_AI.Event(data,"decision: "..action.." ("..score..")") end
end
