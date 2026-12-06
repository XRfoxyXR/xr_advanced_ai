local A,T=XR_AI.Agent,XR_AI.Tests
local function test(n,f) T.Register('agent',n,f) end
test('agent_independent',function() local a,b=A.New(),A.New(); A.Record(a,'SEARCH','ARRIVED',1); return b.experience.SEARCH==nil and #b.history==0 end)
test('agent_history_bound',function() local a=A.New(); for i=1,30 do A.Record(a,'SEARCH','ARRIVED',i) end; return #a.history==12 and a.history[1].time==19 end)
test('agent_success',function() local a=A.New(); A.Record(a,'SEARCH','ARRIVED',1); return a.experience.SEARCH.value>0 end)
test('agent_failure',function() local a=A.New(); A.Record(a,'INVESTIGATE','NO_GROUND',1); return a.experience.INVESTIGATE.value<0 end)
test('agent_interrupted_neutral',function() local a=A.New(); A.Record(a,'SEARCH','INTERRUPTED',1); return a.experience.SEARCH==nil end)
test('agent_regroup_neutral',function() local a=A.New(); A.Record(a,'REGROUP','ARRIVED',1); return a.experience.REGROUP==nil end)
test('agent_bounded',function() local a=A.New(); for i=1,100 do A.Record(a,'SEARCH','ARRIVED',i) end; return a.experience.SEARCH.value<=1 end)
test('agent_no_override',function() local a=A.New(); a.experience.SEARCH={count=10,value=1}; local s={SEARCH=0,NATIVE=20}; A.Adjust(a,s,true,1); return s.SEARCH==0 and s.NATIVE==20 end)
test('agent_score_positive',function() local a=A.New(); a.experience.SEARCH={count=10,value=1}; local s={SEARCH=30}; A.Adjust(a,s,true,1); return s.SEARCH==38 end)
test('agent_score_negative',function() local a=A.New(); a.experience.SEARCH={count=10,value=-1}; local s={SEARCH=30}; A.Adjust(a,s,true,1); return s.SEARCH==22 end)
test('agent_ineligible',function() local a=A.New(); a.experience.SEARCH={count=10,value=1}; local s={SEARCH=30}; A.Adjust(a,s,false,1); return s.SEARCH==30 end)
test('agent_minimum_evidence',function() local a=A.New(); A.Record(a,'SEARCH','ARRIVED',1); local s={SEARCH=30}; A.Adjust(a,s,true,1); return s.SEARCH==30 end)
test('agent_plan_stable',function() local a=A.New(); local p=A.Plan(a,'SEARCH','MEMORY','a',1); return A.Plan(a,'SEARCH','MEMORY','a',2)==p and a.revision==1 end)
test('agent_plan_change',function() local a=A.New(); A.Plan(a,'SEARCH','MEMORY','a',1); local p=A.Plan(a,'SEARCH','MEMORY','b',2); return p.revision==2 and p.since==2 end)
test('agent_progress',function() local a=A.New(); A.Plan(a,'SEARCH','MEMORY','a',1); A.Progress(a,'RUNNING',true); return a.plan.phase=='EXECUTE' end)
test('agent_complete',function() local a=A.New(); A.Plan(a,'SEARCH','MEMORY','a',1); A.Record(a,'SEARCH','ARRIVED',2); A.Progress(a,'ARRIVED',true); return a.plan.phase=='COMPLETE' end)
test('agent_observe',function() local a=A.New(); A.Plan(a,'SEARCH','MEMORY','a',1); A.Progress(a,'RUNNING',false); return a.plan.phase=='OBSERVE' end)
test('agent_review',function() local a=A.New(); A.Plan(a,'SEARCH','MEMORY','a',1); A.Progress(a,'NO_GROUND',true); return a.plan.phase=='REVIEW' end)
test('agent_learning_disabled',function() local a=A.New(); A.Record(a,'SEARCH','ARRIVED',1,false); return #a.history==1 and a.experience.SEARCH==nil end)
test('agent_old_revision',function() local a=A.New(); A.Plan(a,'SEARCH','MEMORY','a',1); A.Plan(a,'SEARCH','MEMORY','b',2); A.Record(a,'SEARCH','ARRIVED',3,true,1); A.Progress(a,'ARRIVED',true); return a.plan.phase~='COMPLETE' and a.experience.SEARCH.count==1 end)
test('agent_restart',function() local a=A.New(); A.Plan(a,'SEARCH','MEMORY','a',1); A.Record(a,'SEARCH','ARRIVED',2); A.Progress(a,'RUNNING',true); return a.plan.phase=='EXECUTE' and a.plan.result==nil end)
test('agent_scale',function() local a=A.New(); a.experience.SEARCH={count=5,value=1}; local s={SEARCH=30}; A.Adjust(a,s,true,.5); return s.SEARCH==34 end)
T.Register('agent','agent_live',function()
    if not A.Enabled() then return nil end
    local found=false
    for n,d in pairs(XR_AI.NPCs or {}) do
        if IsValid(n) and d.agent and d.agent.plan then
            found=true
            local a=d.agent
            if #a.history>A.HistoryLimit or a.plan.revision~=a.revision or not a.plan.phase then return false end
            for _,e in pairs(a.experience) do if e.value < -1 or e.value > 1 or e.count<1 then return false end end
        end
    end
    if found then return true end
end,true)
