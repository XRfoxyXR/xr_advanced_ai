-- Class tuning is separate from group identity and from individual personality.
XR_AI.Classes = {
    combine_soldier={training=0.75, sight=1.00, memory=1.00, interval=1.00, resilience=0.75, learning=0.70},
    combine_elite={training=0.95, sight=1.15, memory=1.40, interval=0.75, resilience=0.95, learning=0.90},
    combine_prison_guard={training=0.80, sight=1.05, memory=1.10, interval=0.90, resilience=0.80, learning=0.75},
    metropolice={training=0.40, sight=0.85, memory=0.75, interval=1.20, resilience=0.40, learning=0.45},
    rebel={training=0.60, sight=0.95, memory=0.90, interval=1.05, resilience=0.55, learning=0.75},
    rebel_medic={training=0.60, sight=0.95, memory=0.90, interval=1.05, resilience=0.65, learning=0.70}
}
function XR_AI.GetClassID(npc)
    local class=npc:GetClass()
    local model=string.lower(npc:GetModel() or "")
    if class=="npc_combine_s" then
        if model=="models/combine_super_soldier.mdl" then return "combine_elite" end
        if model=="models/combine_soldier_prisonguard.mdl" then return "combine_prison_guard" end
        return "combine_soldier"
    elseif class=="npc_metropolice" then return "metropolice"
    elseif class=="npc_citizen" then
        if npc:HasSpawnFlags(SF_CITIZEN_MEDIC or 131072) then return "rebel_medic" end
        return "rebel"
    end
end
function XR_AI.InitClass(npc,data)
    data.classID=XR_AI.GetClassID(npc)
    local c=XR_AI.Classes[data.classID]
    if not c then return end
    local t=XR_AI.GetTuning(data)
    data.skills={training=c.training, sightRange=XR_AI.Config.SightRange*c.sight*t.sight,
        memoryDuration=XR_AI.Config.MemoryDuration*c.memory*t.memory,
        updateInterval=XR_AI.Config.Interval*c.interval/t.reaction, hearingScale=t.hearing, difficulty=t.level, resilience=c.resilience,
        learning=c.learning}
end
