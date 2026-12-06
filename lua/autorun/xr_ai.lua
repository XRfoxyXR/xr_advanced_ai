if SERVER then
    AddCSLuaFile("xr_ai/client.lua")
    AddCSLuaFile("xr_ai/menu.lua")
    AddCSLuaFile("xr_ai/telemetry_client.lua")
    XR_AI = XR_AI or {}
    XR_AI.Version = "0.6.3"
    XR_AI.Name = "XR Advanced AI"
    for _, name in ipairs({"config", "settings", "profiles", "classes", "memory", "perception", "groups", "social", "motivation", "utility", "actions", "decision", "debug", "telemetry", "core"}) do
        include("xr_ai/" .. name .. ".lua")
    end
    print("[XR AI] Version " .. XR_AI.Version .. " loaded")
else
    include("xr_ai/client.lua")
    include("xr_ai/menu.lua")
    include("xr_ai/telemetry_client.lua")
end
