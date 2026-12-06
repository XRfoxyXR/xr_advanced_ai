-- Presentation only: never changes health, resources or medical timers.
local V={}
XR_AI.Visuals=V
local function report(n,d,event,p,detail)
    if XR_AI.TelemetryMedical then XR_AI.TelemetryMedical(n,d,event,p,detail) end
end
function V.Stop(n,d)
    local a=d.visualAction
    if not a then return end
    d.visualAction=nil
    if not IsValid(n) then return end
    if a.layer and n:IsValidLayer(a.layer) and n:GetLayerSequence(a.layer)==a.sequence then
        n:RemoveLayer(a.layer,0.1,0.1)
    end
    if n:GetTarget()==a.patient then n:SetTarget(IsValid(a.previousTarget) and a.previousTarget or NULL) end
    if n:IsCurrentSchedule(SCHED_TARGET_FACE) then n:ClearSchedule() end
    n:SetNW2Bool('XR_AI_Treating',false)
end
function V.Start(n,d,p)
    V.Stop(n,d)
    local a={patient=p,previousTarget=n:GetTarget(),mode='fallback'}
    d.visualAction=a
    n:SetTarget(p)
    n:SetSchedule(SCHED_TARGET_FACE)
    n:SetNW2Bool('XR_AI_Treating',true)
    -- Only use explicitly medical sequences, never unrelated attack/reload gestures.
    for _,name in ipairs({'heal','heal_other','give_health','medic_heal','heal_player'}) do
        local seq,duration=n:LookupSequence(name)
        if seq and seq>=0 and duration and duration>0 then
            local ok,layer=pcall(n.AddGestureSequence,n,seq,true)
            if ok and layer and layer>=0 and n:IsValidLayer(layer) then
                a.layer=layer; a.sequence=seq; a.mode=name
                break
            end
        end
    end
    report(n,d,'visual_started',p,{mode=a.mode,model=n:GetModel()})
end
function V.Update(n,d,p)
    local a=d.visualAction
    if not a then return end
    if n:GetTarget()==p then n:SetIdealYawAndUpdate((p:GetPos()-n:GetPos()):Angle().y) end
end
function V.Success(n,d,p)
    n:EmitSound('items/smallmedkit1.wav',60,100,0.7)
    p:SetNW2Float('XR_AI_HealedUntil',CurTime()+1.2)
    V.Stop(n,d)
end
hook.Add('OnNPCKilled','XR_AI.VisualCleanup',function(n)
    local d=XR_AI.NPCs and XR_AI.NPCs[n]
    if d then V.Stop(n,d) end
    for medic,data in pairs(XR_AI.NPCs or {}) do
        if data.visualAction and data.visualAction.patient==n then V.Stop(medic,data) end
    end
end)
