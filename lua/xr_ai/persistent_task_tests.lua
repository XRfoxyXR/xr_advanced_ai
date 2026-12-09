local P=XR_AI.PersistentTasks
local T=XR_AI.Tests
local function test(name,fn) T.Register('persistent_tasks','persistent_'..name,fn) end
local function task() return P.New(1,'g','RALLY:1',{},0) end
test('assigned',function() local t=task(); return t.status=='ASSIGNED' and t.failures==0 and P.Ready(t,0) end)
test('accept_issue',function() local t=task(); return P.Accept(t,1) and P.Issue(t,2) and t.status=='RUNNING' and t.attempts==1 end)
test('arrival',function() local t=task(); P.Issue(t,1); return P.Result(t,'ARRIVED',2,true,false) and t.status=='COMPLETED' and not P.Ready(t,20) end)
test('fallback_outside',function() local t=task(); return P.Result(t,'NEAR',2,false,false) and t.status=='RETRY_WAIT' and t.result=='OUTSIDE_TARGET' and t.failures==1 end)
test('retry_gate',function() local t=task(); P.Result(t,'STUCK',2,false,false); return not P.Ready(t,9.99) and P.Ready(t,10) and not P.Accept(t,3) end)
test('retry_resume',function() local t=task(); P.Issue(t,0); P.Result(t,'STUCK',2,false,false); P.Accept(t,10); P.Issue(t,10); return t.status=='RUNNING' and t.attempts==2 and t.retryAt==nil end)
test('retry_limit',function() local t=task(); for i=1,3 do P.Result(t,'BLOCKED',i*10,false,false) end; return t.status=='FAILED' and t.failures==3 and not P.Ready(t,100) end)
test('temporary_interrupt',function() local t=task(); P.Issue(t,1); return P.Result(t,'INTERRUPTED',2,false,true) and t.status=='SUSPENDED' and t.failures==0 and P.Accept(t,3) end)
test('schedule_interrupt',function() local t=task(); return P.Result(t,'INTERRUPTED',2,false,false) and t.failures==1 and t.status=='RETRY_WAIT' end)
test('retarget_no_failure',function() local t=task(); return P.Result(t,'RETARGETED',2,false,false) and t.status=='SUSPENDED' and t.failures==0 end)
test('suspension_limit',function() local t=task(); P.Suspend(t,2,'OTHER_ACTION'); P.Suspend(t,20,'OTHER_ACTION'); return not P.Expired(t,31) and P.Expired(t,32) end)
test('cancel_terminal',function() local t=task(); return P.Transition(t,'CANCELLED',1,'REPLACED') and not P.Result(t,'ARRIVED',2,true,false) and not P.Accept(t,3) end)
test('unrecognized_not_failure',function() local t=task(); return not P.Result(t,'UNKNOWN',1,false,false) and t.failures==0 end)
test('anchor_small_motion',function() return not P.Reanchor({leader=1,time=0},1,100^2,10) end)
test('anchor_cooldown',function() return not P.Reanchor({leader=1,time=0},1,220^2,7) and P.Reanchor({leader=1,time=0},1,220^2,8) end)
test('anchor_large_motion',function() return P.Reanchor({leader=1,time=0},1,400^2,1) end)
test('anchor_leader_change',function() return P.Reanchor({leader=1,time=0},2,0,1) end)
test('terminal_completion_immutable',function() local t=task(); P.Result(t,'NEAR',1,true,false); return not P.Result(t,'STUCK',2,false,false) and t.status=='COMPLETED' end)
