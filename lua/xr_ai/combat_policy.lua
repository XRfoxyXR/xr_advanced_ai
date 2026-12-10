-- Pure game-NPC decision policy. Scores are preferences, not probabilities.
local P={}
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
P.actions={'COVER','RELOAD','ENGAGE','APPROACH','REPOSITION'}
-- A local geometric sample is not a path or proof of cover.
function P.Space(walkable,blocked,boundary)
    local count=walkable+blocked
    if count<3 then return {known=false,quality=.5,count=count,boundary=boundary} end
    return {known=true,quality=clamp(walkable/count,0,1),count=count,boundary=boundary}
end
function P.Rank(i)
    local s={NATIVE=100,COVER=0,RELOAD=0,ENGAGE=0,APPROACH=0,REPOSITION=0}
    if not i.enabled or not i.visible or not i.sameEnemy or i.scripted or not i.supported or i.level<3 or i.enginePriority then return s end
    local hp=clamp(i.health or 1,0,1); local caution=i.survival or .5
    local training=clamp(i.training or .5,0,1)
    local threshold=.22+.14*caution+.04*(math.min(i.level,5)-3)
    if hp<=threshold then s.COVER=145+20*(1-hp)
    elseif i.level>=4 and hp<.7 and i.damage>=.35 and i.pressure>=.45 then s.COVER=135 end
    if i.level>=4 then
        if i.empty and i.reload then s.RELOAD=135 elseif i.reload and i.lowAmmo and i.followReload then s.RELOAD=132 elseif i.reload and i.lowAmmo and i.level>=5 and i.pressure<.4 then s.RELOAD=116 end
        if not i.empty and i.engage and i.inRange and hp>.45 and i.pressure<.65 then s.ENGAGE=104+8*(i.aggression or .5)+4*(i.support or 0)+3*(i.readiness or .5) end
        if not i.empty and i.approach and not i.inRange and hp>.65 and i.pressure<.4 and (i.aggression or .5)>.5 then s.APPROACH=108+5*(i.support or 0)+3*training end
        if i.level>=5 and i.reposition and hp>.35 and hp<.8 and i.pressure>=.45 and i.tooClose then s.REPOSITION=120 end
        if i.role=="medic" and s.APPROACH>0 then s.APPROACH=math.max(0,s.APPROACH-8) end
        if i.role=="support" and s.ENGAGE>0 then s.ENGAGE=s.ENGAGE+3 end
        if i.level>=5 and i.peerApproaching and s.APPROACH>0 then s.APPROACH=s.APPROACH-6 end
        if i.level>=5 and i.space and i.space.known then
            local adjust=6*(i.space.quality-.5)
            if s.APPROACH>0 then s.APPROACH=s.APPROACH+adjust end
            if s.REPOSITION>0 then s.REPOSITION=s.REPOSITION+adjust end
        end
    end
    for _,a in ipairs(P.actions) do
        if (i.blocked and i.blocked[a]) or (i.available and not i.available[a]) then s[a]=0
        elseif s[a]>0 and i.learning and i.level>=4 and ((i.evidence or {})[a] or 0)>=2 then s[a]=s[a]+clamp((i.bias or {})[a] or 0,-4,4) end
    end
    return s
end
function P.Plan(action,empty,lowAmmo)
    if action=='COVER' then return {goal='RECOVER',steps={'COVER', (empty or lowAmmo) and 'RELOAD' or 'REASSESS'}} end
    if action=='RELOAD' then return {goal='READY_WEAPON',steps={'RELOAD','REASSESS'}} end
    if action=='APPROACH' then return {goal='REACH_GAME_RANGE',steps={'APPROACH','REASSESS'}} end
    if action=='REPOSITION' then return {goal='CHANGE_POSITION',steps={'REPOSITION','REASSESS'}} end
    if action=='ENGAGE' then return {goal='ENGAGE_VISIBLE',steps={'ENGAGE','REASSESS'}} end
    return {goal='DELEGATE',steps={'NATIVE'}}
end
function P.Reason(a,hp,level,caution)
    if a=='COVER' then return hp<=.22+.14*(caution or .5)+.04*(math.min(level,5)-3) and 'COMBAT_LOW_HEALTH' or 'COMBAT_PRESSURE' end
    return 'COMBAT_'..a
end
function P.Select(s)
    local best='NATIVE'; for _,a in ipairs(P.actions) do if s[a]>s[best] then best=a end end; return best
end
function P.Review(i)
    if i.cancelled then return 'CANCELLED',0 end
    if i.dead then return 'DEAD',0 end
    if not i.matched then return 'UNCONFIRMED',0 end
    if i.health<i.startHealth-.15 then return 'HEALTH_LOSS',-1 end
    if i.action=='COVER' and i.occluded and i.moved and i.health>=i.startHealth then return 'OCCLUDED_AFTER_MOVE',1 end
    if i.action=='RELOAD' and i.clip and i.startClip and i.clip>i.startClip then return 'CLIP_INCREASED',1 end
    if i.action=='APPROACH' and i.distance and i.startDistance and i.distance<i.startDistance-64 then return 'DISTANCE_REDUCED',1 end
    if i.action=='REPOSITION' and i.moved and i.health>=i.startHealth then return 'POSITION_CHANGED',0 end
    if i.action=='ENGAGE' and i.clip and i.startClip and i.clip<i.startClip then return 'CLIP_DECREASED',0 end
    return 'UNCONFIRMED',0
end
function P.Record(b,action,result,reward,learning)
    b.counts=b.counts or {}; b.counts[result]=math.min(1000000,(b.counts[result] or 0)+1)
    b.bias=b.bias or {}; b.history=b.history or {}
    if learning and reward~=0 then
        b.evidence=b.evidence or {}; b.evidence[action]=math.min(10000,(b.evidence[action] or 0)+1)
        b.bias[action]=clamp((b.bias[action] or 0)*.9+reward,-4,4)
    end
    b.history[#b.history+1]={action=action,result=result,reward=reward}
    if #b.history>16 then table.remove(b.history,1) end
end
return P
