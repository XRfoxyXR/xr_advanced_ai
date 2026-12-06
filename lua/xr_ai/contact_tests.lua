local T,R=XR_AI.Tests,XR_AI.ContactReports
local function test(name,fn) T.Register('contact_reports',name,fn) end
test('contact_fresh',function() return R.Fresh({time=10},12) end)
test('contact_expired',function() return not R.Fresh({time=10},16) end)
test('contact_future',function() return not R.Fresh({time=10},9) end)
test('contact_missing',function() return not R.Fresh(nil,10) end)
test('contact_newest',function() local a,b={time=10,sender=1},{time=11,sender=2}; return R.Choose(a,b,12)==b end)
test('contact_stable_tie',function() local a,b={time=10,sender=1},{time=10,sender=2}; return R.Choose(a,b,12)==a and R.Choose(b,a,12)==a end)
test('contact_no_stale_candidate',function() local a,b={time=10,sender=1},{time=2,sender=2}; return R.Choose(a,b,12)==a end)

local O=XR_AI.Observer
T.Register('regression','observer_director_admin',function() return O.CanInteract(true,true,'director',true)==true end)
T.Register('regression','observer_director_nonadmin',function() return not O.CanInteract(true,false,'director',true) end)
T.Register('regression','observer_spectator',function() return not O.CanInteract(true,true,'spectator',true) end)
T.Register('regression','observer_director_disabled',function() return not O.CanInteract(true,true,'director',false) end)
T.Register('regression','observer_tool_allowlist',function() return O.ToolAllowed('weapon_physgun') and O.ToolAllowed('gmod_tool') and not O.ToolAllowed('weapon_ar2') end)
