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
-- Coordination is based only on public flag assignments, never hidden NPC positions.
local function assigned(id,side,epoch)
 return {gameGoal={id=id,side=side or 'Combine',epoch=epoch or 1}}
end
test('coordination_free_before_near',function()
 local pts={point(1,20),point(2,900)}
 return M.Choose(pts,'Combine',origin(),nil,0,{[1]=1})==pts[2]
end)
test('coordination_share_when_all_claimed',function()
 local pts={point(1,20),point(2,900)}
 return M.Choose(pts,'Combine',origin(),nil,0,{[1]=2,[2]=1})==pts[2]
end)
test('coordination_equal_load_distance',function()
 local pts={point(1,20),point(2,900)}
 return M.Choose(pts,'Combine',origin(),nil,0,{[1]=1,[2]=1})==pts[1]
end)
test('coordination_same_faction_only',function()
 local pts={point(1,20),point(2,900)}; local a=assigned(1); local b=assigned(2,'Resistance')
 local c=M.ClaimCounts(pts,{a,b},nil,'Combine',1)
 return c[1]==1 and c[2]==nil
end)
test('coordination_exclude_requester',function()
 local pts={point(1,20)}; local a=assigned(1)
 return next(M.ClaimCounts(pts,{a},a,'Combine',1))==nil
end)
test('coordination_ignore_old_epochs_and_captured',function()
 local pts={point(1,20,'Combine'),point(2,900)}
 return next(M.ClaimCounts(pts,{assigned(1),assigned(2,'Combine',0)},nil,'Combine',1))==nil
end)
test('coordination_release_missing_group',function()
 local pts={point(1,20),point(2,900)}; local a,b=assigned(1),assigned(2)
 local groups={a,b}; assert(M.ClaimCounts(pts,groups,nil,'Combine',1)[1]==1)
 groups[1]=nil
 return M.Choose(pts,'Combine',origin(),nil,0,M.ClaimCounts(pts,groups,nil,'Combine',1))==pts[1]
end)
test('coordination_existing_goal_stays',function()
 local pts={point(1,20),point(2,900)}; local g=assigned(1).gameGoal; g.blocked={}
 local _,p=M.UpdateGoal(pts,'Combine',g,origin(),1,false,{[1]=2})
 return p==pts[1]
end)
test('coordination_blocked_free_flag',function()
 local pts={point(1,20),point(2,900)}
 return M.Choose(pts,'Combine',origin(),{[2]=45},1,{[1]=1})==pts[1]
end)
test('coordination_next_after_capture',function()
 local pts={point(1,20,'Combine'),point(2,900),point(3,50)}; local g=assigned(1).gameGoal; g.blocked={}
 local _,p,why=M.UpdateGoal(pts,'Combine',g,origin(),1,false,{[3]=1})
 return p==pts[2] and why=='CAPTURED'
end)
