-- Normalized simulated internal variables, not actual emotions.
local function clamp(x) return math.Clamp(x,0,1) end
local function approach(value,target,dt,tau)
    return clamp(value+(target-value)*(1-math.exp(-dt/tau)))
end
function XR_AI.UpdateMotivation(npc,data,now)
    local p=data.personality
    local m=data.motivation or {fear=0,stress=0,confidence=p.courage,alertness=0.15,morale=0.8,fatigue=0,damageShock=0}
    data.motivation=m
    local dt=math.Clamp(now-(m.updated or now-0.25),0,1)
    m.updated=now
    local health=data.health
    local damage=math.max(0,(m.previousHealth or health)-health)
    m.previousHealth=health
    m.damageShock=clamp(m.damageShock*math.exp(-dt/8)+damage*2)
    local social=data.social or {}
    local resilience=data.skills and data.skills.resilience or 0.75
    local stressFactor=1.3-0.4*resilience
    local danger=clamp((social.alert or 0)*0.12+(data.visibleCount or 0)*0.28+(data.memoryAge and 0.18 or 0)+m.damageShock*0.55+(data.heard and (data.soundPriority or 0)/250 or 0))
    m.danger=danger
    m.fear=approach(m.fear,clamp(danger*(1.3-p.courage)+(1-health)*p.survival),dt,2)
    m.stress=approach(m.stress,clamp((danger*0.7+m.damageShock*0.6+(1-health)*0.25+(social.loss or 0)*0.25+(social.peerStress or 0)*0.12)*stressFactor),dt,3)
    m.confidence=approach(m.confidence,clamp(p.courage*0.6+health*0.4-m.fear*0.5+(social.support or 0)*0.12),dt,4)
    m.morale=approach(m.morale,clamp(0.35+health*0.45+p.discipline*0.2-m.stress*0.3-(social.loss or 0)*0.25+(social.commandSupport or 0)*0.08),dt,8)
    m.alertness=approach(m.alertness,clamp(0.15+danger*0.8),dt,2)
    local moving=npc:GetVelocity():Length2D()>20
    m.fatigue=clamp(m.fatigue+dt*(moving and 0.012 or -0.025))
    m.safety=clamp((1-health)*p.survival+m.fear*0.4+m.stress*0.25)
    -- Needs are simulated preferences; they never change health or combat stats.
    m.restNeed=approach(m.restNeed or 0, m.fatigue, dt, 3)
    m.interest=approach(m.interest or p.curiosity, clamp(p.curiosity*(1-m.safety)*(1-m.fatigue)),dt,4)
    m.recovery=not moving and danger<0.2 and damage==0
    m.damageRecent=m.damageShock
end
