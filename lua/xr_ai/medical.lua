-- Server-only medical ability for stock NPCs without a native medic role.
local M={Range=900,Reach=100,Charges=4,Amount=15,Cooldown=5,Duration=1.5}
XR_AI.Medical=M
local function valid(n) return IsValid(n) and n:Health()>0 end
local function emit(n,d,event,p,extra)
    XR_AI.Event(d,'medical: '..event..(IsValid(p) and (' #'..p:EntIndex()) or ''))
    if XR_AI.TelemetryMedical then XR_AI.TelemetryMedical(n,d,event,p,extra) end
end
function M.Init(d)
    if d.medical then return end
    d.medical={charges=M.Charges,healed=0,treatments=0,nextHeal=0,status='IDLE'}
end
local function allied(n,d,p)
    local other=XR_AI.NPCs[p]
    if n==p or not valid(p) or not other then return false end
    if (d.profile.name=='Rebel')~=(other.profile.name=='Rebel') then return false end
    local a,b=n:Disposition(p),p:Disposition(n)
    return a~=D_HT and b~=D_HT and a~=D_FR and b~=D_FR
end
local function safe(n,d)
    return XR_AI.Config.Control:GetBool() and not XR_AI.IsPaused() and not d.stableContact and not IsValid(n:GetEnemy()) and n:GetNPCState()~=NPC_STATE_SCRIPT and n:GetNPCState()~=NPC_STATE_DEAD and n:Health()/math.max(1,n:GetMaxHealth())>0.25 and (not d.motivation or d.motivation.danger<0.6)
end
local function eligible(n,d,p)
    return allied(n,d,p) and p:GetMaxHealth()>0 and p:Health()<p:GetMaxHealth() and n:GetPos():DistToSqr(p:GetPos())<=M.Range^2 and n:Visible(p)
end
function M.Cancel(n,d,reason)
    local m=d.medical
    if not m then return end
    XR_AI.Visuals.Safe('Stop',n,d)
    if m.patient then emit(n,d,'cancelled',m.patient,{reason=reason}) end
    if m.moving and IsValid(n) and n:IsCurrentSchedule(SCHED_FORCED_GO) then n:ClearSchedule() end
    m.patient=nil; m.started=nil; m.moving=nil; m.deadline=nil; m.status=reason or 'IDLE'
end
function M.Score(n,d,now)
    if d.specialization~='medic' or d.classID=='rebel_medic' then return 0 end
    M.Init(d)
    local m=d.medical
    if not safe(n,d) or m.charges<=0 or now<m.nextHeal then return 0 end
    if m.patient and eligible(n,d,m.patient) then return 90 end
    local best,score
    for _,p in ipairs(ents.FindInSphere(n:GetPos(),M.Range)) do
        if eligible(n,d,p) and p:Health()/p:GetMaxHealth()<=0.8 then
            local s=75+20*(1-p:Health()/p:GetMaxHealth())-10*n:GetPos():Distance(p:GetPos())/M.Range
            if not score or s>score then best,score=p,s end
        end
    end
    d.medicalCandidate=best
    return score and math.floor(score) or 0
end
function M.Execute(n,d,now)
    local m=d.medical
    if not m or not safe(n,d) or d.specialization~='medic' or m.charges<=0 then M.Cancel(n,d,'UNAVAILABLE'); return end
    if now<m.nextHeal then return end
    if not m.patient then
        local p=d.medicalCandidate
        if not eligible(n,d,p) then return end
        m.patient=p; m.deadline=now+12; m.status='APPROACH'; emit(n,d,'selected',p)
    end
    local p=m.patient
    if not eligible(n,d,p) or now>m.deadline then M.Cancel(n,d,'INVALID_OR_TIMEOUT'); m.nextHeal=now+2; return end
    if n:GetPos():DistToSqr(p:GetPos())>M.Reach^2 then
        XR_AI.Visuals.Safe('Stop',n,d)
        m.started=nil; m.status='APPROACH'
        if not m.moving or now>=(m.nextMove or 0) then
            n:SetLastPosition(p:GetPos()); n:SetSchedule(SCHED_FORCED_GO)
            m.moving=true; m.nextMove=now+2
        end
        d.execution='MEDICAL_APPROACH'; return
    end
    if m.moving and n:IsCurrentSchedule(SCHED_FORCED_GO) then n:ClearSchedule() end
    m.moving=nil
    if not m.started then m.started=now; emit(n,d,'treatment_started',p); XR_AI.Visuals.Safe('Start',n,d,p) end
    XR_AI.Visuals.Safe('Update',n,d,p)
    m.status='TREATING'; d.execution='MEDICAL_TREATING'
    if now-m.started<M.Duration then return end
    local before=p:Health(); p:SetHealth(math.min(p:GetMaxHealth(),before+M.Amount))
    local amount=p:Health()-before
    if amount>0 then
        m.charges=m.charges-1; m.healed=m.healed+amount; m.treatments=m.treatments+1
    end
    -- Commit the complete medical state before any presentation or reporting.
    m.patient=nil; m.started=nil; m.deadline=nil; m.nextHeal=now+M.Cooldown; m.status='COOLDOWN'; d.execution='MEDICAL_DONE'
    if amount>0 then
        XR_AI.Visuals.Safe('Success',n,d,p)
        emit(n,d,'healed',p,{amount=amount,before=before,after=p:Health(),charges=m.charges})
    else
        XR_AI.Visuals.Safe('Stop',n,d)
    end
end
function M.Snapshot(d)
    if d.specialization~='medic' then return nil end
    if d.classID=='rebel_medic' then return {mode='native'} end
    M.Init(d)
    local m=d.medical
    return {mode='xr',charges=m.charges,capacity=M.Charges,healed=m.healed,treatments=m.treatments,status=m.status,visual=d.visualAction and d.visualAction.mode,patient=IsValid(m.patient) and m.patient:EntIndex() or nil}
end
