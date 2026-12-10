local P=XR_AI.Combat.Policy
local function input(changes)
    local i={enabled=true,visible=true,sameEnemy=true,scripted=false,supported=true,level=4,survival=.5,health=.2,damage=0,pressure=0,aggression=.8}
    for k,v in pairs(changes or {}) do i[k]=v end; return i
end
local function register(name,fn) XR_AI.Tests.Register('combat','combat_'..name,fn) end
local function test(name,changes,expected) register(name,function() return P.Select(P.Rank(input(changes)))==expected end) end
test('low_health',{},'COVER')
test('healthy',{health=1},'NATIVE')
test('disabled',{enabled=false},'NATIVE')
test('no_visibility',{visible=false},'NATIVE')
test('different_enemy',{sameEnemy=false},'NATIVE')
test('scripted',{scripted=true},'NATIVE')
test('unsupported',{supported=false},'NATIVE')
test('basic',{level=2},'NATIVE')
test('cooldown',{blocked={COVER=true}},'NATIVE')
test('pressure',{health=.6,damage=.5,pressure=.6},'COVER')
test('pressure_basic',{level=3,health=.6,damage=.5,pressure=.6},'NATIVE')
test('personality_cautious',{level=3,health=.32,survival=1},'COVER')
test('personality_bold',{level=3,health=.32,survival=0},'NATIVE')
test('native_interrupt',{enginePriority=true},'NATIVE')
test('reload',{health=.8,empty=true,reload=true},'RELOAD')
test('reload_cover_priority',{health=.1,empty=true,reload=true},'COVER')
test('reload_basic',{level=3,health=.8,empty=true,reload=true},'NATIVE')
test('reload_low_ammo',{level=5,health=.8,lowAmmo=true,reload=true},'RELOAD')
test('reload_followup',{health=.8,lowAmmo=true,reload=true,followReload=true},'RELOAD')
test('engage',{health=.8,engage=true,inRange=true},'ENGAGE')
test('engage_empty',{health=.8,engage=true,inRange=true,empty=true},'NATIVE')
test('engage_no_range',{health=.8,engage=true,inRange=false},'NATIVE')
test('approach',{health=.9,approach=true,inRange=false},'APPROACH')
test('approach_pressure',{health=.9,approach=true,inRange=false,pressure=.7},'NATIVE')
test('reposition',{level=5,health=.6,reposition=true,tooClose=true,pressure=.5},'REPOSITION')
test('reposition_basic',{level=4,health=.6,reposition=true,tooClose=true,pressure=.5},'NATIVE')
test('missing_schedule',{available={}},'NATIVE')
test('learn_no_override',{enabled=false,learning=true,evidence={COVER=5},bias={COVER=99}},'NATIVE')
register('learning_evidence',function()
    local i=input({learning=true,bias={COVER=4},evidence={COVER=1}}); local a=P.Rank(i).COVER; i.evidence.COVER=2; return P.Rank(i).COVER==a+4
end)
register('learning_bound',function()
    local b={}; for _=1,100 do P.Record(b,'COVER','OK',1,true) end
    return b.bias.COVER==4 and #b.history==16 and b.evidence.COVER==100
end)
register('learning_disabled',function() local b={}; P.Record(b,'COVER','OK',1,false); return not b.bias.COVER and #b.history==1 end)
register('learning_independent',function() local a,b={},{}; P.Record(a,'COVER','OK',1,true); P.Record(b,'COVER','NO',-1,true); return a.bias.COVER==1 and b.bias.COVER==-1 end)
register('role_support',function() local i=input({health=.9,engage=true,inRange=true}); local a=P.Rank(i).ENGAGE; i.role='support'; return P.Rank(i).ENGAGE>a end)
register('peer_coordination',function() local i=input({level=5,health=.9,approach=true}); local a=P.Rank(i).APPROACH; i.peerApproaching=true; return P.Rank(i).APPROACH<a end)
register('cover_plan',function() local a=P.Plan('COVER',true,false); return a.goal=='RECOVER' and a.steps[2]=='RELOAD' end)
local function review(name,changes,expected,reward)
    register('review_'..name,function()
        local i={action='COVER',matched=true,health=.4,startHealth=.4,occluded=true,moved=true}
        for k,v in pairs(changes) do i[k]=v end
        local a,b=P.Review(i); return a==expected and b==reward
    end)
end
review('cover',{},'OCCLUDED_AFTER_MOVE',1)
review('no_movement',{moved=false},'UNCONFIRMED',0)
review('no_match',{matched=false},'UNCONFIRMED',0)
review('cancel',{cancelled=true},'CANCELLED',0)
review('health_loss',{health=.1},'HEALTH_LOSS',-1)
review('dead',{dead=true},'DEAD',0)
review('reload',{action='RELOAD',startClip=0,clip=10},'CLIP_INCREASED',1)
review('approach',{action='APPROACH',distance=200,startDistance=400},'DISTANCE_REDUCED',1)
review('engage',{action='ENGAGE',startClip=10,clip=7},'CLIP_DECREASED',0)
review('reposition',{action='REPOSITION'},'POSITION_CHANGED',0)
register('audit_match',function() return XR_AI.ControlAudit.Classify({enabled=true,control=true,combatActive=true,combatMatches=true})=='XR_COMBAT_SCHEDULE_MATCH' end)
register('audit_mismatch',function() return XR_AI.ControlAudit.Classify({enabled=true,control=true,combatActive=true,combatMatches=false})=='XR_COMBAT_SCHEDULE_MISMATCH' end)
register('audit_pause',function() return XR_AI.ControlAudit.Classify({enabled=true,control=true,paused=true,combatActive=true,combatMatches=true})=='PAUSED' end)

register('paired_layout',function()
    local f=XR_AI.CombatBenchmark.Fixtures(true)
    return #f==4 and f[1].n==5 and f[2].n==5 and f[3].n==5 and f[4].n==5 and f[1].mirror==f[2].mirror and f[3].mirror==f[4].mirror and f[1].mirror~=f[3].mirror and f[1].enabledSide~=f[2].enabledSide and f[3].enabledSide~=f[4].enabledSide
end)
register('legacy_layout',function()
    local f=XR_AI.CombatBenchmark.Fixtures(false)
    return #f==4 and f[1].n==1 and f[2].n==1 and f[3].n==5 and f[4].n==5 and f[1].enabledSide==nil
end)

register('space_unknown',function() local s=P.Space(1,1,1); return not s.known and s.quality==.5 end)
register('space_known',function() local s=P.Space(3,1,2); return s.known and s.quality==.75 and s.count==4 and s.boundary==2 end)
register('space_movement_bias',function()
    local i=input({level=5,health=.9,approach=true,space=P.Space(4,0,0)}); local a=P.Rank(i).APPROACH; i.space=P.Space(0,4,0); return a>P.Rank(i).APPROACH
end)
register('space_never_overrides_visibility',function()
    local i=input({visible=false,level=5,health=.9,approach=true,space=P.Space(4,0,0)}); return P.Select(P.Rank(i))=='NATIVE'
end)
