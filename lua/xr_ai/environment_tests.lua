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
    test('live_memory_bounds',function() local count=0; for _,d in pairs(XR_AI.NPCs) do if d.environment then count=count+1; if table.Count(d.environment.memory)>M.Limit then return false end end end; if count==0 then return nil end; return true end)
    test('live_scan_activity',function() for _,d in pairs(XR_AI.NPCs) do if d.environment and d.environment.scans>0 then return true end end; return nil end)
    file.CreateDir('xr_ai'); file.CreateDir('xr_ai/tests')
    local path='xr_ai/tests/environment_'..os.date('%Y%m%d_%H%M%S')..'.json'
    file.Write(path,util.TableToJSON(report,true))
    for _,r in ipairs(report.tests) do local msg='[XR AI Test] '..r.status..' '..r.name; if IsValid(p) then p:PrintMessage(HUD_PRINTCONSOLE,msg) else print(msg) end end
    if IsValid(p) then p:ChatPrint('[XR AI] Отчёт: garrysmod/data/'..path) else print(path) end
end
concommand.Add('xr_ai_test_environment',run)
