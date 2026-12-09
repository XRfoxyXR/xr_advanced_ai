function XR_AI.Decide(npc, data)
    local now = XR_AI.Now()
    XR_AI.Prune(data, now)
    for ent in pairs(data.memory) do if not XR_AI.IsHostile(npc,ent) then data.memory[ent]=nil end end
    XR_AI.Perceive(npc, data, now)
    data.health = math.Clamp(npc:Health()/math.max(npc:GetMaxHealth(),1),0,1)
    data.visible = IsValid(data.target)
    if data.visible then data.lastContact = now end
    data.stableContact = data.visible or (data.lastContact and now-data.lastContact < XR_AI.Config.ContactGrace and next(data.memory) ~= nil)
    data.memoryAge = nil
    for _, record in pairs(data.memory) do
        local age = now - record.time
        if not data.memoryAge or age < data.memoryAge then data.memoryAge = age end
    end
    local previous = data.state
    if data.stableContact then data.state = "CONTACT"
    elseif data.memoryAge then data.state = "REMEMBERED"
    elseif data.heard then data.state = "HEARD"
    else data.state = "IDLE" end
    if previous ~= data.state then XR_AI.Event(data, previous .. " -> " .. data.state) end
    XR_AI.Environment.Update(npc,data,now)
    XR_AI.FactionKnowledge.Update(npc,data,now)
    XR_AI.UpdateSocial(npc, data, now)
    XR_AI.ContactReports.Publish(npc,data,now)
    XR_AI.ContactReports.Update(npc,data,now)
    XR_AI.UpdateMotivation(npc, data, now)
    XR_AI.Tactical.Update(data,now)
    XR_AI.Evaluate(npc, data, now)
    XR_AI.PersistentTasks.Selected(npc,data,now)
    XR_AI.Agent.BeforeExecution(data,now)
    XR_AI.Execute(npc, data, now)
    XR_AI.Agent.AfterExecution(data)
end
