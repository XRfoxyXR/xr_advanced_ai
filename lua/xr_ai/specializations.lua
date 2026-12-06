-- Independent specialization; medical abilities are implemented separately.
function XR_AI.InitSpecialization(data)
    if not data.specialization then
        data.specialization=data.classID=="rebel_medic" and "medic" or "generalist"
        data.specializationSource="default"
    end
end
function XR_AI.SetSpecialization(npc,id)
    local data=XR_AI.NPCs and XR_AI.NPCs[npc]
    if not IsValid(npc) or not data or npc:Health()<=0 then return false end
    if id~="auto" and not XR_AI.SpecializationByID[id] then return false end
    local old=data.specialization
    if id=="auto" then data.specialization=nil; XR_AI.InitSpecialization(data)
    else data.specialization=id; data.specializationSource="manual" end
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
