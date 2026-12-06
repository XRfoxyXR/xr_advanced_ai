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
