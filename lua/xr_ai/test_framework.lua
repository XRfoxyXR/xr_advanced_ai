-- Non-destructive server test registry. No fake PASS for missing runtime conditions.
local T={cases={},serial=0}; XR_AI.Tests=T
local limits=setmetatable({},{__mode='k'})
function T.Register(suite,name,fn,live)
    for _,r in ipairs(T.cases) do assert(r.name~=name,'duplicate test '..name) end
    T.cases[#T.cases+1]={suite=suite,name=name,fn=fn,live=live==true}
end
function T.Collect(mode)
    local report={version=XR_AI.Version,map=game.GetMap(),suite=mode,tests={},summary={PASS=0,FAIL=0,SKIP=0}}
    for _,r in ipairs(T.cases) do
        if mode=='all' or (mode=='quick' and not r.live) or mode==r.suite then
            local start=SysTime(); local ok,result=pcall(r.fn)
            local status=not ok and 'FAIL' or result==nil and 'SKIP' or result==true and 'PASS' or 'FAIL'
            report.tests[#report.tests+1]={name=r.name,suite=r.suite,status=status,ms=(SysTime()-start)*1000,error=not ok and tostring(result) or nil}
            report.summary[status]=report.summary[status]+1
        end
    end
    return report
end
function T.Run(p,mode)
    if IsValid(p) and not p:IsAdmin() then return end
    if IsValid(p) then if (limits[p] or 0)>CurTime() then return end; limits[p]=CurTime()+1 end
    mode=mode or 'all'
    local known={all=true,quick=true,environment=true,navigation=true,regression=true,tactical=true,contact_reports=true,agent=true,sandbox=true,control_audit=true,persistent_tasks=true,faction_knowledge=true,kernel=true,combat=true}
    if not known[mode] then return end
    local report=T.Collect(mode)
    file.CreateDir('xr_ai'); file.CreateDir('xr_ai/tests'); T.serial=T.serial+1
    local path='xr_ai/tests/'..mode..'_'..os.date('%Y%m%d_%H%M%S')..'_'..T.serial..'.json'
    file.Write(path,util.TableToJSON(report,true))
    local function say(msg) if IsValid(p) then p:PrintMessage(HUD_PRINTCONSOLE,msg) else print(msg) end end
    for _,r in ipairs(report.tests) do say('[XR AI Test] '..r.status..' '..r.name..(r.error and (' : '..r.error) or '')) end
    local s=report.summary; local msg=string.format('[XR AI] PASS %d / FAIL %d / SKIP %d. garrysmod/data/%s',s.PASS,s.FAIL,s.SKIP,path)
    say(msg); if IsValid(p) then p:ChatPrint(msg) end
end
concommand.Add('xr_ai_test',function(p,_,args) T.Run(p,args[1]) end)
