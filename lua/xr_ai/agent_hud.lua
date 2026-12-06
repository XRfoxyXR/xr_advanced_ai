-- Only administrators in observer mode receive compact diagnostic snapshots.
util.AddNetworkString('XR_AI_AgentHUD')
local enabled=setmetatable({},{__mode='k'})
net.Receive('XR_AI_AgentHUD',function(len,p)
    if len~=1 or not IsValid(p) or not p:IsAdmin() then return end
    local now=CurTime(); if (p.XRNextAgentHUD or 0)>now then return end
    p.XRNextAgentHUD=now+.25; enabled[p]=net.ReadBool()
end)
timer.Create('XR_AI.AgentHUD',.4,0,function()
    for p,on in pairs(enabled) do
        if not IsValid(p) or not p:IsAdmin() then enabled[p]=nil
        elseif on then
            local rows={}
            if XR_AI.Config.Debug:GetBool() and XR_AI.Config.Enabled:GetBool() and XR_AI.Agent.Enabled() and XR_AI.Observer.Active(p) then
                local eye=p:EyePos(); local near={}
                for npc,d in pairs(XR_AI.NPCs) do
                    if IsValid(npc) and npc:Health()>0 and d.agent and d.agent.plan then
                        local dist=eye:DistToSqr(npc:GetPos()); if dist<=1600^2 then near[#near+1]={npc=npc,d=d,dist=dist} end
                    end
                end
                if XR_AI.NextAgents then
                    for e in pairs(XR_AI.NextAgents.Agents) do
                        if IsValid(e) and e.XRState then local dist=eye:DistToSqr(e:GetPos()); if dist<=1600^2 then near[#near+1]={npc=e,experimental=true,dist=dist} end end
                    end
                end
                table.sort(near,function(a,b) return a.dist<b.dist end)
                for i=1,math.min(#near,24) do
                    local v=near[i]; local pos=v.npc:WorldSpaceCenter()
                    local tr=util.TraceLine({start=eye,endpos=pos,filter=p,mask=MASK_VISIBLE})
                    if not tr.Hit or tr.Entity==v.npc then
                        if v.experimental then
                            local phase=XR_AI.IsPaused() and 'PAUSED' or v.npc.XRState.phase
                            rows[#rows+1]={entity=v.npc,experimental=true,phase=phase,mode=v.npc.XRMode}
                        else
                        local a=v.d.agent.plan
                        local e=v.d.exploration; local o=XR_AI.SquadTasks.Order(v.d,XR_AI.Now())
                        local recent=e and e.last=='DONE' and e.lastTime and XR_AI.Now()-e.lastTime<=2 and a.action=='NATIVE' and a.reason=='IDLE'
                        rows[#rows+1]={entity=v.npc,id=v.d.id,goal=a.goal,reason=a.reason,phase=a.phase,action=a.action,layout=o and o.layout,recentExplore=not not recent}
                        end
                        if #rows>=12 then break end
                    end
                end
            end
            net.Start('XR_AI_AgentHUD'); net.WriteTable(rows); net.Send(p)
        end
    end
end)
