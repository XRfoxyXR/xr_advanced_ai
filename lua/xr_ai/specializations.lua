-- Random game specialization is independent of native class, weapon and command role.
local pool={{"generalist",40},{"assault",10},{"medic",10},{"scout",10},{"support",10},{"heavy",7},{"engineer",7},{"sniper",6}}
function XR_AI.RollSpecialization(classID,roll)
    if classID=="rebel_medic" then return "medic" end
    local n=math.floor(tonumber(roll) or math.random(1,100))
    n=math.max(1,math.min(100,n))
    for _,entry in ipairs(pool) do
        n=n-entry[2]; if n<=0 then return entry[1] end
    end
    return "generalist"
end
function XR_AI.InitSpecialization(data,randomize)
    if data.specialization then return end
    data.specialization=randomize and XR_AI.RollSpecialization(data.classID) or (data.classID=="rebel_medic" and "medic" or "generalist")
    data.specializationSource=randomize and data.classID~="rebel_medic" and "random" or "default"
end
function XR_AI.SetSpecialization(npc,id,source)
    local data=XR_AI.NPCs and XR_AI.NPCs[npc]
    if not IsValid(npc) or not data or npc:Health()<=0 then return false end
    if id~="auto" and id~="random" and not XR_AI.SpecializationByID[id] then return false end
    local old=data.specialization
    if id=="auto" then data.specialization=nil; XR_AI.InitSpecialization(data)
    elseif id=="random" then data.specialization=nil; XR_AI.InitSpecialization(data,true)
    else data.specialization=id; data.specializationSource=source or "manual" end
    if old~=data.specialization then
        if XR_AI.Medical then XR_AI.Medical.Cancel(npc,data,"SPECIALIZATION_CHANGED") end
        XR_AI.Event(data,"specialization: "..tostring(old).." -> "..data.specialization)
    end
    if XR_AI.TelemetrySpecialization then XR_AI.TelemetrySpecialization(npc,data,old) end
    return true
end
concommand.Add("xr_ai_specialization",function(ply,_,args)
    if not IsValid(ply) or not ply:IsAdmin() then return end
    local npc=ply:GetEyeTrace().Entity
    local ok=XR_AI.SetSpecialization(npc,args[1])
    local msg=ok and ("[XR AI] "..XR_AI.NPCs[npc].id..": "..XR_AI.NPCs[npc].specialization) or "[XR AI] Aim at a registered NPC and select a valid specialization."
    ply:PrintMessage(HUD_PRINTCONSOLE,msg)
    ply:ChatPrint(msg)
end)

-- Resolve only opted-in builder slots; explicit selections remain unchanged.
function XR_AI.BalancedSpecializations(rows,rng)
    rng=rng or math.random
    local result,counts,pending={},{},{}
    local function put(i,s) result[i]=s; counts[s]=(counts[s] or 0)+1 end
    for i,r in ipairs(rows) do
        if r.spec=='balanced' and r.classID~='rebel_medic' then pending[#pending+1]=i
        elseif r.spec=='auto' or r.spec=='balanced' then put(i,r.classID=='rebel_medic' and 'medic' or 'generalist')
        elseif r.spec=='random' then put(i,XR_AI.RollSpecialization(r.classID,rng(1,100)))
        else put(i,r.spec) end
    end
    for i=#pending,2,-1 do local j=rng(1,i); pending[i],pending[j]=pending[j],pending[i] end
    if #rows>=4 and #pending>0 and not counts.medic then put(table.remove(pending),"medic") end
    for _,i in ipairs(pending) do
        local choices={}; local least=math.huge
        for _,v in ipairs(XR_AI.Specializations) do
            local n=counts[v.id] or 0
            if n<least then choices={v.id}; least=n elseif n==least then choices[#choices+1]=v.id end
        end
        put(i,choices[rng(1,#choices)])
    end
    return result
end
