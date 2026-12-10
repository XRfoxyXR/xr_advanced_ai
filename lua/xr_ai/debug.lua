util.AddNetworkString("XR_AI_Inspect")
function XR_AI.Snapshot(npc,data)
    local p=data.personality
    return {combat=XR_AI.Combat.Snapshot(data),persistentTask=XR_AI.PersistentTasks.Snapshot(data),agent=XR_AI.Agent.Snapshot(data),contactResponse=data.contactResponse,allyContact=XR_AI.ContactReports.Snapshot(data,XR_AI.Now()),tactical=data.tactical, environment=XR_AI.Environment.Snapshot(data), fixedSquad=data.fixedSquad, squadOrder=XR_AI.SquadTasks.Snapshot(data), leadership=XR_AI.Leadership.Snapshot(data), medical=XR_AI.Medical.Snapshot(data), paused=XR_AI.IsPaused(), specialization=data.specialization, specializationSource=data.specializationSource, classID=data.classID, skills=data.skills, social=data.social, group=XR_AI.GroupSnapshot(data), rawVisible=data.visible, stableContact=not not data.stableContact, outcomes=data.outcomes, lastOutcome=data.lastOutcome, motivation=data.motivation, id=data.id, state=data.state, hp=npc:Health(), maxhp=npc:GetMaxHealth(), visible=data.visibleCount, memory=table.Count(data.memory), age=data.memoryAge, heard=data.heard and data.heard.kind, soundAge=data.heard and XR_AI.Now()-data.heard.time, curiosity=p.curiosity, soundPriority=data.soundPriority, distance=data.actionDistance, courage=p.courage, aggression=p.aggression, discipline=p.discipline, survival=p.survival, events=data.events, action=data.action, score=data.score, scores=data.scores, reason=data.reason, execution=XR_AI.IsPaused() and "PAUSED" or data.execution, control=XR_AI.Config.Control:GetBool(), schedule=npc:GetCurrentSchedule()}
end
timer.Create("XR_AI.Inspector",0.25,0,function()
    for _,ply in ipairs(player.GetHumans()) do
        if ply:IsAdmin() then
            local result={}
            if XR_AI.Config.Enabled:GetBool() and XR_AI.Config.Debug:GetBool() then
                local npc=ply:GetEyeTrace().Entity
                local data=XR_AI.NPCs and XR_AI.NPCs[npc]
                if IsValid(npc) and data then result=XR_AI.Snapshot(npc,data) end
            end
            net.Start("XR_AI_Inspect")
            net.WriteTable(result)
            net.Send(ply)
        end
    end
end)
concommand.Add("xr_ai_dump",function(ply)
    if not IsValid(ply) or not ply:IsAdmin() then return end
    local npc=ply:GetEyeTrace().Entity
    local data=XR_AI.NPCs[npc]
    local message=data and util.TableToJSON(XR_AI.Snapshot(npc,data),true) or "[XR AI] Look at a registered NPC."
    for _,line in ipairs(string.Explode("\n",message)) do
        if #line < 230 then ply:PrintMessage(HUD_PRINTCONSOLE,line) else
            for i=1,#line,200 do ply:PrintMessage(HUD_PRINTCONSOLE,line:sub(i,i+199)) end
        end
    end
end)
