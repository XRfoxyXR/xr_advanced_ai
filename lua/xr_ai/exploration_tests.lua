local E,T=XR_AI.Exploration,XR_AI.Tests
local function test(n,f) T.Register('agent',n,f) end
local function r(k,quality) return {key=k,pos=Vector(200,0,0),localSeen=true,walkable=true,age=1,distance=200,height=0,quality=quality or 1} end
local function first(a,b) return a end
test('explore_independent',function() local a,b=E.New(),E.New(); E.Mark(a,'a',1); return not b.visited.a end)
test('explore_local_only',function() local x=r('a'); x.localSeen=false; return not E.Select(E.New(),{x},1) end)
test('explore_reject_stale',function() local x=r('a'); x.age=16; return not E.Select(E.New(),{x},1) end)
test('explore_reject_blocked',function() local x=r('a'); x.walkable=false; return not E.Select(E.New(),{x},1) end)
test('explore_reject_height',function() local x=r('a'); x.height=49; return not E.Select(E.New(),{x},1) end)
test('explore_reject_near_far',function() local x,y=r('a'),r('b'); x.distance=100; y.distance=401; return not E.Select(E.New(),{x,y},1) end)
test('explore_quality_tie',function() return E.Select(E.New(),{r('b'),r('a'),r('c',.5)},1).key=='a' end)
test('explore_visited',function() local s=E.New(); E.Mark(s,'a',1); return E.Select(s,{r('a'),r('b',.5)},1).key=='b' end)
test('explore_memory_bounded',function() local s=E.New(); for i=1,40 do E.Mark(s,tostring(i),i) end; return table.Count(s.visited)==32 and not s.visited['1'] end)
test('explore_memory_expiry',function() local s=E.New(); E.Mark(s,'a',1); E.Prune(s,91); return not s.visited.a end)
test('explore_requires_scan',function() local s=E.New(); E.Start(s,r('a'),0); E.Arrive(s,1,5); E.Tick(s,3,5); return s.task.phase=='OBSERVE' and s.completed==0 end)
test('explore_success',function() local s=E.New(); E.Start(s,r('a'),0); E.Arrive(s,1,5); E.Tick(s,3,6); return s.task==nil and s.completed==1 and s.visited.a==3 and s.next==11 end)
test('explore_cancel_neutral',function() local s=E.New(); E.Start(s,r('a'),0); E.Stop(s,1,'CANCELLED'); return not s.task and not s.visited.a and s.completed==0 and s.failed==0 end)
test('explore_timeout',function() local s=E.New(); E.Start(s,r('a'),0); E.Tick(s,35,0); return s.failed==1 and not s.task end)
test('explore_arrival_not_completion',function() local A=XR_AI.Agent; local a=A.New(); A.Plan(a,'EXPLORE','EXPLORE','a',0); A.Record(a,'EXPLORE','ARRIVED',1,false); A.Progress(a,'ARRIVED',true); return a.plan.phase=='OBSERVE_AREA' end)
test('balanced_unique',function() local rows={}; for i=1,8 do rows[i]={spec='balanced',classID='combine_soldier'} end; local seen={}; for _,s in ipairs(XR_AI.BalancedSpecializations(rows,first)) do seen[s]=true end; return table.Count(seen)==8 end)
test('balanced_preserve_explicit',function() local rows={{spec='medic'},{spec='balanced'},{spec='auto',classID='rebel_medic'},{spec='generalist'}}; local v=XR_AI.BalancedSpecializations(rows,first); return v[1]=='medic' and v[3]=='medic' and v[4]=='generalist' and v[2]~='medic' and v[2]~='generalist' and rows[2].spec=='balanced' end)
test('balanced_native_medic',function() local v=XR_AI.BalancedSpecializations({{spec='balanced',classID='rebel_medic'}},first); return v[1]=='medic' end)
test('balanced_more_than_eight',function() local rows={}; for i=1,12 do rows[i]={spec='balanced'} end; local counts={}; for _,v in ipairs(XR_AI.BalancedSpecializations(rows,first)) do counts[v]=(counts[v] or 0)+1 end; for _,n in pairs(counts) do if n>2 then return false end end; return table.Count(counts)==8 end)
test('balanced_medic_if_slots_available',function() local rows={{spec='generalist'},{spec='generalist'},{spec='support'},{spec='balanced'}}; return XR_AI.BalancedSpecializations(rows,first)[4]=='medic' end)
