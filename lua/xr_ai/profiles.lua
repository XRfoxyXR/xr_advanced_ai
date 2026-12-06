XR_AI.Profiles = {
    npc_combine_s = {name="Combine", aggression={0.70,0.95}, courage={0.75,0.95}, discipline={0.80,1.00}, survival={0.40,0.65}},
    npc_metropolice = {name="Metropolice", aggression={0.40,0.70}, courage={0.35,0.70}, discipline={0.50,0.80}, survival={0.65,0.90}},
    npc_citizen = {name="Rebel", aggression={0.35,0.85}, courage={0.40,0.90}, discipline={0.30,0.70}, survival={0.60,0.95}}
}
function XR_AI.GetProfile(npc)
    if npc:GetClass() == "npc_citizen" and npc:GetInternalVariable("m_Type") ~= 3 then return nil end
    return XR_AI.Profiles[npc:GetClass()]
end
function XR_AI.CreatePersonality(profile)
    local result = {}
    for _, key in ipairs({"aggression", "courage", "discipline", "survival"}) do
        result[key] = math.Rand(profile[key][1], profile[key][2])
    end
    result.curiosity = math.Rand(0.35, 0.85)
    return result
end
