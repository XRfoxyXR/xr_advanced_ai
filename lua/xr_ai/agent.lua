-- Source adapter; the pure agent_core module can run outside Garry's Mod.
local A=include("xr_ai/agent_core.lua"); XR_AI.Agent=A
function A.Enabled() return XR_AI.Config.Agent and XR_AI.Config.Agent:GetBool() end
function A.Ensure(d) d.agent=d.agent or A.New(); return d.agent end
function A.BeforeSelection(d,scores,order,report)
    if not A.Enabled() or not XR_AI.Config.AgentLearning:GetBool() then return end
    local eligible=not d.stableContact and not report and not (order and order.duty~='WAIT')
    A.Adjust(A.Ensure(d),scores,eligible,d.skills and d.skills.learning or 0)
end
function A.BeforeExecution(d,now)
    if not A.Enabled() then return end
    local e=d.actionEvent; local key=''
    if e and e.pos then key=string.format('%d:%d:%d',math.floor(e.pos.x/64),math.floor(e.pos.y/64),math.floor(e.pos.z/64)) end
    local a=A.Ensure(d); local prev=a.revision
    A.Plan(a,d.action,d.reason,key,now)
    if a.revision~=prev then d.execution=nil end
end
function A.AfterExecution(d)
    if A.Enabled() and d.agent then
        A.Progress(d.agent,d.execution,XR_AI.Config.Control:GetBool())
        local p=d.agent.plan; local e=d.exploration
        if p and p.action=='EXPLORE' and e and not e.task and XR_AI.Config.Control:GetBool() then
            p.phase=e.last=='DONE' and 'COMPLETE' or 'REVIEW'
        end
    end
end
function A.Outcome(d,action,result,now)
    if not A.Enabled() or not XR_AI.Config.Control:GetBool() then return end
    local a=A.Ensure(d)
    local reason=d.issuedAction and d.issuedReason or d.reason
    local revision=d.issuedAction and d.issuedPlanRevision or (a.plan and a.plan.revision)
    local learn=XR_AI.Config.AgentLearning:GetBool() and (reason=='SOUND' or reason=='MEMORY')
    A.Record(a,action,result,now,learn,revision or -1)
end
function A.Snapshot(d)
    if not A.Enabled() or not d.agent then return end
    local a=d.agent; return {plan=a.plan,experience=a.experience,historyCount=#a.history,revision=a.revision,exploration=XR_AI.Exploration.Snapshot(d)}
end
