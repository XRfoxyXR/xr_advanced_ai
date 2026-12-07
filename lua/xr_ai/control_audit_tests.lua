local A=XR_AI.ControlAudit
local T=XR_AI.Tests
local function check(name,overrides,expected)
    T.Register('control_audit','audit_'..name,function()
        local s={enabled=true,control=true,paused=false,action='EXPLORE'}
        for k,v in pairs(overrides) do s[k]=v end
        return A.Classify(s)==expected
    end)
end
check('pause_overrides_schedule',{paused=true,issued=4,matches=true},'PAUSED')
check('disabled_overrides_schedule',{enabled=false,issued=4,matches=true},'DISABLED')
check('passive_overrides_schedule',{control=false,issued=4,matches=true},'PASSIVE')
check('matching_schedule',{issued=4,matches=true},'XR_SCHEDULE_MATCH')
check('mismatched_schedule',{issued=4,matches=false},'XR_SCHEDULE_MISMATCH')
check('zero_schedule',{issued=0,matches=true},'XR_SCHEDULE_MATCH')
check('native',{action='NATIVE'},'NATIVE_SELECTED')
check('engine_priority',{engineEnemy=true},'ENGINE_PRIORITY')
check('script_priority',{engineScript=true},'ENGINE_PRIORITY')
check('no_schedule',{},'NO_XR_SCHEDULE')
check('medical_treatment',{medicalActive=true,medicalTreating=true},'XR_MEDICAL_TASK')
check('medical_match',{medicalActive=true,medicalMoving=true,medicalMatches=true},'XR_MEDICAL_SCHEDULE_MATCH')
check('medical_mismatch',{medicalActive=true,medicalMoving=true,medicalMatches=false},'XR_MEDICAL_SCHEDULE_MISMATCH')
check('medical_pending',{medicalActive=true},'XR_MEDICAL_PENDING')
T.Register('control_audit','audit_no_decision',function() return A.Classify({enabled=true,control=true})=='NO_DECISION' end)
T.Register('control_audit','audit_stale_excluded',function()
    local b={}
    A.Record(b,{category='DISABLED',enabled=false,action='NATIVE',contact=true})
    A.Record(b,{category='PAUSED',enabled=true,paused=true,action='NATIVE',contact=true})
    A.Record(b,{category='NATIVE_SELECTED',enabled=true,action='NATIVE',contact=true})
    A.Record(b,{category='NO_XR_SCHEDULE',enabled=true,action='EXPLORE',contact=false})
    return b.total==4 and b.active.total==2 and b.active.actions.NATIVE==1 and b.active.contactActions.NATIVE==1 and b.active.contactActions.EXPLORE==nil
end)
T.Register('control_audit','audit_snapshot_adapter',function()
    -- Mock only the entity methods; real Source scheduling is not exercised here.
    local n={GetCurrentSchedule=function() return 7 end,IsCurrentSchedule=function(_,v) return v==7 end,GetEnemy=function() return nil end,GetNPCState=function() return -1 end}
    if XR_AI.IsPaused() or not XR_AI.Config.Enabled:GetBool() or not XR_AI.Config.Control:GetBool() then return nil end
    local s=A.Snapshot(n,{issued=7,issuedAction='EXPLORE',action='EXPLORE'})
    return s.category=='XR_SCHEDULE_MATCH' and s.schedule==7 and s.issued==7
end)
