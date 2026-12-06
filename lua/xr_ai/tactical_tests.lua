local T=XR_AI.Tactical
local function test(name,fn,live) XR_AI.Tests.Register('tactical',name,fn,live) end
local function state(i,s) return T.Assess(i).state==s end
test('tactical_quiet',function() return state({},'QUIET') end)
test('tactical_contact',function() return state({contact=true,health=1},'ENGAGED') end)
test('tactical_low_health',function() return state({contact=true,health=.2},'STRAINED') end)
test('tactical_pressure',function() return state({contact=true,health=.4,danger=1,stress=1,damage=1,visible=3,fatigue=1},'STRAINED') end)
test('tactical_memory',function() return state({remembered=true},'ALERT') end)
test('tactical_sound',function() return state({heard=true},'ALERT') end)
test('tactical_ally_report',function() return state({allyAlert=.4},'ALERT') end)
test('tactical_recovery',function() return state({health=.5},'RECOVERY') end)
test('tactical_fatigue',function() return state({fatigue=.8},'RECOVERY') end)
test('tactical_task',function() return state({assigned=true},'TASK') end)
test('tactical_priority',function() return state({contact=true,remembered=true,heard=true,assigned=true,health=1},'ENGAGED') end)
test('tactical_bounds',function() local r=T.Assess({health=4,danger=8,stress=5,damage=3,visible=99,morale=2,confidence=2,fatigue=-1}); return r.pressure<=1 and r.pressure>=0 and r.readiness<=1 and r.readiness>=0 end)
test('tactical_hold',function() local a=T.Stabilize(nil,T.Assess({contact=true}),10); local b=T.Stabilize(a,T.Assess({}),11); return b.state=='ENGAGED' and b.reason=='CONTACT_HOLD' and b.since==10 end)
test('tactical_release',function() local a=T.Stabilize(nil,T.Assess({contact=true}),10); return T.Stabilize(a,T.Assess({remembered=true}),12).state=='ALERT' end)
test('tactical_escalation',function() local a=T.Stabilize(nil,T.Assess({}),10); return T.Stabilize(a,T.Assess({contact=true,health=.2}),10.1).state=='STRAINED' end)
test('tactical_live',function() local n=0; for npc,d in pairs(XR_AI.NPCs or {}) do if IsValid(npc) and npc:Health()>0 and d.tactical then local r=d.tactical; n=n+1; if r.pressure<0 or r.pressure>1 or r.readiness<0 or r.readiness>1 or not r.state then return false end end end; if n==0 then return nil end; return true end,true)
