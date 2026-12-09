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
    XR_AI.Version = "0.12.6"
    XR_AI.Name = "XR Advanced AI"
    for _, name in ipairs({"config", "clock", "specializations_shared", "specializations", "settings", "profiles", "player_factions", "classes", "memory", "perception", "groups", "player_squads", "leadership", "formation", "persistent_tasks", "squad_tasks", "player_orders", "player_command", "observer", "poi", "sandbox", "faction_knowledge", "rts", "social", "contact_reports", "motivation", "visuals", "medical", "agent", "exploration", "utility", "position_reservation", "navigation", "spatial_memory", "spatial_selection", "environment", "actions", "tactical", "decision", "control_audit", "debug", "agent_hud", "telemetry", "core", "builder_shared", "builder", "test_framework", "control_audit_tests", "persistent_task_tests", "environment_tests", "test_site", "regression_tests", "tactical_tests", "contact_tests", "agent_tests", "exploration_tests", "movement_layout_tests", "sandbox_tests", "faction_knowledge_tests", "scenario_runner", "stress_tests", "combat_benchmark"}) do
        include("xr_ai/" .. name .. ".lua")
    end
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
