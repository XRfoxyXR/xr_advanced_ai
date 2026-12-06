local N=include('xr_ai/next_agent_core.lua'); local A=XR_AI.Agent; local T=XR_AI.Tests
local function test(name,f) T.Register('nextagent',name,f) end
local function new(c) return N.New(A.New(),c) end
local function row(k,d,v) return {key=k,distance=d,visible=v,pos={}} end
test('nextagent_independent',function() local a,b=new(.5),new(.5); N.Remember(a,'x','DONE',1); return not b.memory.x and a.brain~=b.brain end)
test('nextagent_visible_only',function() return N.Select(new(.5),{row('x',300,false)},0)==nil end)
test('nextagent_range',function() return N.Select(new(.5),{row('x',99,true),row('y',551,true)},0)==nil end)
test('nextagent_personality',function() local rows={row('x',180,true),row('y',410,true)}; return N.Select(new(0),rows,0).key=='x' and N.Select(new(1),rows,0).key=='y' end)
test('nextagent_memory',function() local s=new(.5); N.Remember(s,'x','FAILED',0); return N.Select(s,{row('x',300,true)},1)==nil end)
test('nextagent_memory_expiry',function() local s=new(.5); N.Remember(s,'x','DONE',0); return N.Select(s,{row('x',300,true)},120).key=='x' end)
test('nextagent_memory_bound',function() local s=new(.5); for i=1,40 do N.Remember(s,tostring(i),'DONE',i) end; return table.Count(s.memory)==32 and not s.memory['1'] end)
test('nextagent_arrival_not_completion',function() local s=new(.5); N.Start(s,A,'AUTO','x',{},1); N.Arrive(s,2); return s.task.phase=='OBSERVE' and s.completed==0 and not s.brain.experience.EXPLORE end)
test('nextagent_success',function() local s=new(.5); N.Start(s,A,'AUTO','x',{},1); N.Arrive(s,2); N.Finish(s,A,'DONE',4,true); return s.completed==1 and s.brain.experience.EXPLORE.value>0 and s.memory.x.result=='DONE' end)
test('nextagent_failure',function() local s=new(.5); N.Start(s,A,'AUTO','x',{},1); N.Finish(s,A,'FAILED',2,true); return s.failed==1 and s.brain.experience.EXPLORE.value<0 and s.memory.x.result=='FAILED' end)
test('nextagent_cancel_neutral',function() local s=new(.5); N.Start(s,A,'AUTO','x',{},1); N.Finish(s,A,'CANCELLED',2,true); return s.cancelled==1 and not s.brain.experience.EXPLORE and not s.memory.x end)
test('nextagent_manual_neutral',function() local s=new(.5); N.Start(s,A,'MOVE','x',{},1); N.Finish(s,A,'DONE',2,true); return not s.brain.experience.EXPLORE and not s.brain.experience.REGROUP end)
test('nextagent_learning_off',function() local s=new(.5); N.Start(s,A,'AUTO','x',{},1); N.Finish(s,A,'DONE',2,false); return not s.brain.experience.EXPLORE and s.memory.x~=nil end)
test('nextagent_no_duplicate_finish',function() local s=new(.5); N.Start(s,A,'AUTO','x',{},1); N.Finish(s,A,'DONE',2,true); return not N.Finish(s,A,'DONE',3,true) and s.completed==1 end)
test('nextagent_adaptive_cooldown',function() local s=new(.5); for i=1,2 do N.Start(s,A,'AUTO','x',{},i); N.Finish(s,A,'DONE',i,true) end; return s.next-2<5.5 end)
