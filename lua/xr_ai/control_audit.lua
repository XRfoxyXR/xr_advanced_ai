-- Diagnostic only: a matching schedule is evidence, not proof of movement or exclusive ownership.
local A={}; XR_AI.ControlAudit=A
function A.Classify(s)
    if s.paused then return 'PAUSED' end
    if not s.enabled then return 'DISABLED' end
    if not s.control then return 'PASSIVE' end
    if s.issued~=nil then
        return s.matches and 'XR_SCHEDULE_MATCH' or 'XR_SCHEDULE_MISMATCH'
    end
    if s.medicalActive then
        if s.medicalTreating then return 'XR_MEDICAL_TASK' end
        if s.medicalMoving then return s.medicalMatches and 'XR_MEDICAL_SCHEDULE_MATCH' or 'XR_MEDICAL_SCHEDULE_MISMATCH' end
        return 'XR_MEDICAL_PENDING'
    end
    if s.combatActive then return s.combatMatches and 'XR_COMBAT_SCHEDULE_MATCH' or 'XR_COMBAT_SCHEDULE_MISMATCH' end
    if not s.action then return 'NO_DECISION' end
    if s.action=='NATIVE' then return 'NATIVE_SELECTED' end
    if s.engineEnemy or s.engineScript then return 'ENGINE_PRIORITY' end
    return 'NO_XR_SCHEDULE'
end
function A.Snapshot(npc,d)
    local m=d.medical
    local s={paused=XR_AI.IsPaused(),enabled=XR_AI.Config.Enabled:GetBool(),control=XR_AI.Config.Control:GetBool(),action=d.action,
        issued=d.issued,issuedAction=d.issuedAction,schedule=npc:GetCurrentSchedule(),
        matches=d.issued~=nil and npc:IsCurrentSchedule(d.issued) or false,
        engineEnemy=IsValid(npc:GetEnemy()),engineScript=npc:GetNPCState()==NPC_STATE_SCRIPT,
        medicalActive=not not (m and IsValid(m.patient)),medicalMoving=not not (m and m.moving),
        medicalTreating=not not (m and m.started),medicalMatches=not not (m and m.moving and npc:IsCurrentSchedule(SCHED_FORCED_GO)),
        combatActive=not not (d.combat and d.combat.active),combatMatches=not not (d.combat and d.combat.active and npc:IsCurrentSchedule(d.combat.schedule)),
        contact=not not d.stableContact,execution=d.execution}
    s.category=A.Classify(s)
    return s
end
function A.Record(bucket,s)
    bucket.total=(bucket.total or 0)+1
    bucket.categories=bucket.categories or {}
    bucket.categories[s.category]=(bucket.categories[s.category] or 0)+1
    -- Ignore stale cognition when XR is paused or disabled.
    if s.enabled and not s.paused then
        bucket.active=bucket.active or {total=0,actions={},contactActions={}}
        local b=bucket.active; b.total=b.total+1
        local action=s.action or 'NONE'; b.actions[action]=(b.actions[action] or 0)+1
        if s.contact then b.contactActions[action]=(b.contactActions[action] or 0)+1 end
    end
end
