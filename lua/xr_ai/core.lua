XR_AI.NPCs = {}
local queue, cursor = {}, 1
function XR_AI.Register(npc,randomize)
    if not IsValid(npc) or not npc:IsNPC() or npc:Health() <= 0 or XR_AI.NPCs[npc] then return end
    local profile = XR_AI.GetProfile(npc)
    if not profile then return end
    XR_AI.NPCs[npc] = {id=profile.name .. " #" .. npc:EntIndex(), profile=profile, personality=XR_AI.CreatePersonality(profile), state="IDLE", memory={}, events={}, visibleCount=0}
    XR_AI.InitClass(npc, XR_AI.NPCs[npc])
    if randomize==nil then
        local testing=(XR_AI.Scenarios and XR_AI.Scenarios.Active()) or (XR_AI.StressTests and XR_AI.StressTests.Active()) or (XR_AI.CombatBenchmark and XR_AI.CombatBenchmark.Active())
        randomize=XR_AI.Config.RandomSpecialization:GetBool() and not testing
    end
    XR_AI.InitSpecialization(XR_AI.NPCs[npc],randomize)
    queue[#queue+1] = npc
    if XR_AI.PlayerFactions then XR_AI.PlayerFactions.ApplyNPC(npc,XR_AI.NPCs[npc]) end
    XR_AI.TelemetrySpawn(npc, XR_AI.NPCs[npc])
end
hook.Add("OnEntityCreated", "XR_AI.Register", function(ent)
    timer.Simple(0.1, function() XR_AI.Register(ent) end)
end)
hook.Add("EntityRemoved", "XR_AI.Remove", function(ent) local d=XR_AI.NPCs[ent]; if d then XR_AI.PersistentTasks.Cancel(ent,d,XR_AI.Now(),"NPC_REMOVED") end; XR_AI.NPCs[ent] = nil end)
hook.Add("OnNPCKilled", "XR_AI.Killed", function(ent) local d=XR_AI.NPCs[ent]; if d then XR_AI.Combat.Stop(ent,d,false,false); XR_AI.PersistentTasks.Cancel(ent,d,XR_AI.Now(),"NPC_REMOVED") end; XR_AI.NPCs[ent] = nil end)
for _, ent in ipairs(ents.GetAll()) do XR_AI.Register(ent) end
hook.Add("Think", "XR_AI.Update", function()
    if not XR_AI.Config.Enabled:GetBool() then return end
    local paused=XR_AI.IsPaused()
    local now = XR_AI.Now()
    local count = #queue
    for i=1, math.min(count, XR_AI.Config.ScanBudget) do
        if cursor > #queue then cursor=1 end
        local npc = queue[cursor]
        if not npc then break end
        local data = XR_AI.NPCs[npc]
        if not IsValid(npc) or not data or npc:Health() <= 0 then
            XR_AI.NPCs[npc]=nil
            table.remove(queue,cursor)
        else
            if paused then
                -- Refresh configuration, but do not advance cognition.
                if SysTime()>=(data.nextPausedRefresh or 0) then
                    XR_AI.InitClass(npc,data)
                    data.nextPausedRefresh=SysTime()+0.25
                end
            elseif now >= (data.nextUpdate or 0) then
                XR_AI.InitClass(npc,data)
                data.nextUpdate=now+(data.skills and data.skills.updateInterval or XR_AI.Config.Interval)
                local started = SysTime()
                XR_AI.Decide(npc,data)
                local elapsed=SysTime()-started
                XR_AI.TelemetryDecision(npc,data,elapsed)
                if XR_AI.StressTests then XR_AI.StressTests.Record(npc,data,elapsed) end
            end
            cursor=cursor+1
        end
    end
end)
timer.Remove("XR_AI.Update")
timer.Create("XR_AI.SoundCleanup",1,0,function() if not XR_AI.IsPaused() then XR_AI.CleanSounds(XR_AI.Now()) end end)
concommand.Add("xr_ai_status", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then return end
    local counts={Combine=0,Metropolice=0,Rebel=0}
    for npc,data in pairs(XR_AI.NPCs) do if IsValid(npc) and npc:Health()>0 then counts[data.profile.name]=counts[data.profile.name]+1 end end
    local msg=string.format("[XR AI] v%s | enabled=%s | control=%s | tracked NPCs=%d | Combine=%d | Metropolice=%d | Rebel=%d",XR_AI.Version,tostring(XR_AI.Config.Enabled:GetBool()),tostring(XR_AI.Config.Control:GetBool()),counts.Combine+counts.Metropolice+counts.Rebel,counts.Combine,counts.Metropolice,counts.Rebel)
    if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE,msg) else print(msg) end
end)
