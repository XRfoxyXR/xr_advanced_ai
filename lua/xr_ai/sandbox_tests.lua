local M=include('xr_ai/sandbox_core.lua'); local T=XR_AI.Tests
local function test(n,f) T.Register('sandbox','sandbox_'..n,f) end
local function flag() return {kind='flag',id=1,owner='neutral',progress=0} end
test('capture',function() local p=flag(); for i=1,4 do assert(not M.Step(p,1,0,1)) end; return M.Step(p,1,0,1) and p.owner=='Combine' end)
test('contested',function() local p=flag(); M.Step(p,1,0,1); M.Step(p,1,1,1); return p.progress==0 and p.owner=='neutral' end)
test('empty',function() local p=flag(); M.Step(p,1,0,1); M.Step(p,0,0,1); return p.progress==0 end)
test('change_claim',function() local p=flag(); M.Step(p,1,0,1); M.Step(p,0,1,1); return p.progress==1 and p.claim=='Resistance' end)
test('base',function() local p=flag(); p.kind='base'; return not M.Step(p,1,0,1) and p.progress==0 end)
test('owner',function() local p=flag(); p.owner='Combine'; return not M.Step(p,1,0,1) and p.progress==0 end)
test('recapture',function() local p=flag(); p.owner='Combine'; for i=1,5 do M.Step(p,0,1,1) end; return p.owner=='Resistance' end)
test('bounded_dt',function() local p=flag(); M.Step(p,1,0,100); return p.progress==1 end)
test('choose',function() local p=flag(); local q=flag(); q.id=2; p.owner='Combine'; return M.Choose({q,p},'Combine')==q end)
test('choose_none',function() local p=flag(); p.owner='Combine'; return M.Choose({p},'Combine')==nil and M.Choose({p},'neutral')==nil end)
local function point(id,x,owner)
 return {kind='flag',id=id,owner=owner or 'neutral',pos={x=x,y=0,z=0},radius=256}
end
local function origin(x) return {x=x or 0,y=0,z=0} end
test('nearest_public_flag',function()
 local a,b=point(1,500),point(2,50); return M.Choose({a,b},'Combine',origin())==b
end)
test('distance_tie',function()
 local a,b=point(1,50),point(2,-50); return M.Choose({b,a},'Combine',origin())==a
end)
test('retain_goal',function()
 local a,b=point(1,500),point(2,50); local pts={a,b}
 local g,p=M.UpdateGoal(pts,'Combine',nil,origin(),0,false); assert(p==b)
 g,p=M.UpdateGoal(pts,'Combine',g,origin(500),1,false); return p==b and g.id==2
end)
test('advance_after_capture',function()
 local a,b=point(1,500),point(2,50); local pts={a,b}
 local g,p=M.UpdateGoal(pts,'Combine',nil,origin(),0,false); b.owner='Combine'
 local why; g,p,why=M.UpdateGoal(pts,'Combine',g,origin(),1,false); return p==a and why=='CAPTURED'
end)
test('failed_goal_cooldown',function()
 local a,b=point(1,50),point(2,500); local pts={a,b}; local g,p=M.UpdateGoal(pts,'Combine',nil,origin(),0,false)
 local why; g,p,why=M.UpdateGoal(pts,'Combine',g,origin(),10,true); assert(p==b and why=='UNREACHABLE')
 b.owner='Combine'; g,p=M.UpdateGoal(pts,'Combine',g,origin(),54,false); assert(p==nil)
 g,p=M.UpdateGoal(pts,'Combine',g,origin(),55,false); return p==a
end)
test('removed_goal',function()
 local a,b=point(1,50),point(2,500); local pts={a,b}; local g,p=M.UpdateGoal(pts,'Combine',nil,origin(),0,false)
 pts[1]=nil; local why; g,p,why=M.UpdateGoal(pts,'Combine',g,origin(),1,false); return p==b and why=='INVALID'
end)
test('objective_preempts_routine_collection',function()
 local p=point(1,0); return M.UseGoal('REGROUP','SPREAD',false,p) and M.UseGoal('IDLE','QUIET',false,p) and M.UseGoal('RECOVERY','HEALTH_OR_FATIGUE',false,p)
end)
test('objective_respects_authority_and_temporary_states',function()
 local p=point(1,0)
 return not M.UseGoal('IDLE','QUIET',true,p) and not M.UseGoal('REGROUP','PLAYER_MOVE',false,p) and not M.UseGoal('COMBAT','MEMBER_CONTACT',false,p) and not M.UseGoal('ALERT','MEMBER_MEMORY',false,p) and not M.UseGoal('INVESTIGATE','MEMBER_SOUND',false,p) and not M.UseGoal('IDLE','QUIET',false,nil)
end)
