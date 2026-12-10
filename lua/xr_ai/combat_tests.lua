local B=XR_AI.Combat
local function test(name,changes,expected)
    XR_AI.Tests.Register('combat','combat_'..name,function()
        local i={enabled=true,visible=true,sameEnemy=true,scripted=false,supported=true,level=4,active=false,cooldown=false,survival=.5,health=.2,damage=0,pressure=0}
        for k,v in pairs(changes) do i[k]=v end
        return B.Choose(i)==expected
    end)
end
test('low_health',{},'COVER')
test('healthy',{health=1},'NATIVE')
test('disabled',{enabled=false},'NATIVE')
test('no_visibility',{visible=false},'NATIVE')
test('different_enemy',{sameEnemy=false},'NATIVE')
test('scripted',{scripted=true},'NATIVE')
test('unsupported',{supported=false},'NATIVE')
test('basic',{level=2},'NATIVE')
test('cooldown',{cooldown=true},'NATIVE')
test('hold',{active=true,cooldown=true,health=.8},'COVER')
test('pressure',{health=.6,damage=.5,pressure=.6},'COVER')
test('pressure_basic',{level=3,health=.6,damage=.5,pressure=.6},'NATIVE')
test('personality_cautious',{level=3,health=.32,survival=1},'COVER')
test('personality_bold',{level=3,health=.32,survival=0},'NATIVE')
XR_AI.Tests.Register('combat','combat_audit_match',function()
    return XR_AI.ControlAudit.Classify({enabled=true,control=true,combatActive=true,combatMatches=true})=='XR_COMBAT_SCHEDULE_MATCH'
end)
XR_AI.Tests.Register('combat','combat_audit_mismatch',function()
    return XR_AI.ControlAudit.Classify({enabled=true,control=true,combatActive=true,combatMatches=false})=='XR_COMBAT_SCHEDULE_MISMATCH'
end)
XR_AI.Tests.Register('combat','combat_audit_pause',function()
    return XR_AI.ControlAudit.Classify({enabled=true,control=true,paused=true,combatActive=true,combatMatches=true})=='PAUSED'
end)
