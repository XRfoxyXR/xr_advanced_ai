if SERVER then
    AddCSLuaFile("xr_ai/sandbox_client.lua")
    AddCSLuaFile("xr_ai/environment_client.lua")
    AddCSLuaFile("xr_ai/agent_hud_client.lua")
    AddCSLuaFile("xr_ai/player_orders_client.lua")
    AddCSLuaFile("xr_ai/poi_client.lua")
    AddCSLuaFile("xr_ai/rts_client.lua")
    AddCSLuaFile("xr_ai/builder_shared.lua")
    AddCSLuaFile("xr_ai/builder_client.lua")
    AddCSLuaFile("xr_ai/client.lua")
    AddCSLuaFile("xr_ai/visuals_client.lua")
    AddCSLuaFile("xr_ai/specializations_shared.lua")
    AddCSLuaFile("xr_ai/menu.lua")
    AddCSLuaFile("xr_ai/telemetry_client.lua")
    XR_AI = XR_AI or {}
    XR_AI.Version = "0.13.0"
    XR_AI.Name = "XR Advanced AI"
    local Registry = include("xr_ai/kernel/registry.lua")
    local Events = include("xr_ai/kernel/events.lua")
    XR_AI.Kernel = {registry=Registry.New(), events=Events.New()}
    local kernel=XR_AI.Kernel
    local previous
    for _, name in ipairs(include("xr_ai/kernel/legacy_manifest.lua")) do
        local id=name
        kernel.registry.Register(id,previous and {previous} or {},function()
            include("xr_ai/" .. id .. ".lua")
        end)
        previous=id
    end
    kernel.registry.Register("kernel_tests",{previous},function() include("xr_ai/kernel/tests.lua") end)
    local ok,failed,err=kernel.registry.Start()
    if not ok then error("[XR AI] Module "..failed.." failed: "..err) end
    kernel.events.Emit("kernel.ready",{version=XR_AI.Version})
    concommand.Add("xr_ai_modules",function(ply)
        if IsValid(ply) and not ply:IsAdmin() then return end
        local status=kernel.registry.Status()
        local function say(msg) if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE,msg) else print(msg) end end
        say("[XR AI] Kernel: "..status.phase)
        for _,module in ipairs(status.modules) do say(module.id..": "..module.state) end
    end)
    print("[XR AI] Version " .. XR_AI.Version .. " loaded")
else
    XR_AI = XR_AI or {}
    include("xr_ai/specializations_shared.lua")
    include("xr_ai/client.lua")
    include("xr_ai/visuals_client.lua")
    include("xr_ai/menu.lua")
    include("xr_ai/builder_shared.lua")
    include("xr_ai/builder_client.lua")
    include("xr_ai/telemetry_client.lua")
    include("xr_ai/player_orders_client.lua")
    include("xr_ai/poi_client.lua")
    include("xr_ai/rts_client.lua")
    include("xr_ai/environment_client.lua")
    include("xr_ai/agent_hud_client.lua")
    include("xr_ai/sandbox_client.lua")
end
