-- Server-authoritative settings. No arbitrary console commands from clients.
local allowed, defaults = {}, {}
local function setting(name, default, lo, hi)
    local cv=GetConVar(name) or CreateConVar(name,tostring(default),FCVAR_ARCHIVE,"XR AI setting",lo,hi)
    allowed[name]={cv=cv,lo=lo,hi=hi}
    defaults[name]=default
    return cv
end
for _,key in ipairs({"enabled","debug","log","control","groups","social","squad_tasks","persistent_tasks","faction_knowledge","tactical","combat","contact_reports","agent","agent_learning","exploration","random_specialization"}) do
    setting("xr_ai_"..key,1,0,1)
end
setting("xr_ai_move_layout",2,0,2)
XR_AI.Difficulty=setting("xr_ai_difficulty",2,1,6)
XR_AI.Presets={
    {0.8,0.65,0.7,0.8}, {1,1,1,1}, {1.1,1.2,1.2,1.1},
    {1.2,1.45,1.4,1.2}, {1.3,1.7,1.6,1.3}
}
local keys={"sight","memory","reaction","hearing"}
for _,key in ipairs(keys) do setting("xr_ai_custom_"..key,100,50,175) end
for _,key in ipairs({"combine","metropolice","rebel"}) do setting("xr_ai_scale_"..key,100,50,150) end
function XR_AI.GetTuning(data)
    local level=math.Clamp(XR_AI.Difficulty:GetInt(),1,6)
    local v=XR_AI.Presets[level] or {}
    local scale=allowed["xr_ai_scale_"..string.lower(data.profile.name)].cv:GetFloat()/100
    local out={level=level}
    for i,key in ipairs(keys) do
        out[key]=math.Clamp((v[i] or allowed["xr_ai_custom_"..key].cv:GetFloat()/100)*scale,0.35,2)
    end
    return out
end
util.AddNetworkString("XR_AI_SettingsRequest")
util.AddNetworkString("XR_AI_SettingsState")
util.AddNetworkString("XR_AI_SettingsSet")
local function send(ply)
    local values={}
    for name,item in pairs(allowed) do values[name]=item.cv:GetFloat() end
    net.Start("XR_AI_SettingsState") net.WriteTable(values) net.Send(ply)
end
local function permitted(ply) return IsValid(ply) and ply:IsAdmin() end
net.Receive("XR_AI_SettingsRequest",function(_,ply)
    if not permitted(ply) then return end
    if (ply.XRSettingsRequest or 0)>CurTime() then return end
    ply.XRSettingsRequest=CurTime()+0.2
    send(ply)
end)
net.Receive("XR_AI_SettingsSet",function(len,ply)
    if not permitted(ply) or len>1024 then return end
    if (ply.XRSettingsSet or 0)>CurTime() then return end
    ply.XRSettingsSet=CurTime()+0.12
    local name=net.ReadString()
    if name=="reset" then
        for key,value in pairs(defaults) do allowed[key].cv:SetInt(value) end
    else
        local item=allowed[name]
        if not item then return end
        local value=net.ReadFloat()
        if value~=value or value==math.huge or value==-math.huge then return end
        item.cv:SetInt(math.floor(math.Clamp(value,item.lo,item.hi)+0.5))
        if string.StartWith(name,"xr_ai_custom_") then XR_AI.Difficulty:SetInt(6) end
    end
    send(ply)
end)
