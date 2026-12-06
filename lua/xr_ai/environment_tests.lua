-- Non-destructive server self-checks; no NPC spawning, no changes to live orders.
local M=XR_AI.SpatialMemory
local function run(p)
    if IsValid(p) and not p:IsAdmin() then return end
    local report={version=XR_AI.Version,map=game.GetMap(),tests={}}
    local function test(name,fn)
        local ok,result=pcall(fn)
        report.tests[#report.tests+1]={name=name,status=ok and (result==nil and 'SKIP' or result and 'PASS' or 'FAIL') or 'FAIL',error=not ok and tostring(result) or nil}
    end
    local function rec(x,time,source) return {pos=Vector(x,0,0),time=time,source=source,walkable=true,slope=1} end
    test('cell_quantization',function() return M.Key(Vector(1,0,0))==M.Key(Vector(127,0,0)) and M.Key(Vector(-1,0,0))~=M.Key(Vector(0,0,0)) end)
    test('memory_limit',function() local m={}; for i=1,60 do M.Put(m,rec(i*128,60,'local'),60) end; return table.Count(m)==48 end)
    test('expiry',function() local m={}; M.Put(m,rec(0,0,'local'),0); M.Prune(m,46); return next(m)==nil end)
    test('no_stale_overwrite',function() local m={}; M.Put(m,rec(0,10,'local'),10); return not M.Put(m,rec(0,9,'shared'),10) end)
    test('local_priority',function() local m={}; M.Put(m,rec(0,10,'local'),10); return not M.Put(m,rec(0,10,'shared'),10) end)
    test('position_score',function() return M.Score({walkable=false,slope=1})==0 and M.Score({walkable=true,slope=1})==1 end)
    test('classify_open',function() return M.Classify({walkable=true,slope=1})=='open_sample' end)
    test('classify_boundary',function() return M.Classify({walkable=true,slope=1,obstacle=true})=='boundary' end)
    test('classify_incline',function() return M.Classify({walkable=true,slope=0.8})=='incline' end)
    test('classify_rejected',function() return M.Classify({walkable=false,slope=0.5})=='steep' and M.Classify({walkable=false,slope=1})=='blocked' end)
    test('quality_decay',function() local r=rec(0,0,'local'); return M.Quality(r,0)==1 and M.Quality(r,45)==0 end)
    test('shared_confidence',function() local r=rec(0,0,'shared'); return M.Quality(r,0)==0.75 end)
    test('summary_excludes_expired',function() local m={a=rec(0,0,'local'),b=rec(128,46,'shared')}; local q=M.Summarize(m,46); return q.count==1 and q.open_sample==1 and q.quality==0.75 end)
    test('live_assessment',function() local seen=false; for _,d in pairs(XR_AI.NPCs) do if d.environment then local q=M.Summarize(d.environment.memory,XR_AI.Now()); seen=true; if q.count>M.Limit or q.quality<0 or q.quality>1 or q.count~=q.open_sample+q.boundary+q.incline+q.steep+q.blocked then return false end end end; if not seen then return nil end; return true end)
    test('live_memory_bounds',function() local count=0; for _,d in pairs(XR_AI.NPCs) do if d.environment then count=count+1; if table.Count(d.environment.memory)>M.Limit then return false end end end; if count==0 then return nil end; return true end)
    test('live_scan_activity',function() for _,d in pairs(XR_AI.NPCs) do if d.environment and d.environment.scans>0 then return true end end; return nil end)
    file.CreateDir('xr_ai'); file.CreateDir('xr_ai/tests')
    local path='xr_ai/tests/environment_'..os.date('%Y%m%d_%H%M%S')..'.json'
    file.Write(path,util.TableToJSON(report,true))
    for _,r in ipairs(report.tests) do local msg='[XR AI Test] '..r.status..' '..r.name; if IsValid(p) then p:PrintMessage(HUD_PRINTCONSOLE,msg) else print(msg) end end
    if IsValid(p) then p:ChatPrint('[XR AI] Отчёт: garrysmod/data/'..path) else print(path) end
end
concommand.Add('xr_ai_test_environment',run)
