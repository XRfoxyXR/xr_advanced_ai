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
    n:SetNW2Bool('XR_AI_Treating',false)
    if a.layer and n:IsValidLayer(a.layer) and n:GetLayerSequence(a.layer)==a.sequence then
        n:RemoveLayer(a.layer,0.1,0.1)
    end
end
function V.Start(n,d,p)
    if not IsValid(n) or not IsValid(p) then return end
    V.Stop(n,d)
    local a={patient=p,mode='fallback'}
    d.visualAction=a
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
    if IsValid(n) and IsValid(p) then n:SetIdealYawAndUpdate((p:GetPos()-n:GetPos()):Angle().y) end
end
function V.Success(n,d,p)
    V.Stop(n,d)
    if IsValid(n) then n:EmitSound('items/smallmedkit1.wav',60,100,0.7) end
    if IsValid(p) then p:SetNW2Float('XR_AI_HealedUntil',CurTime()+1.2) end
end
function V.Safe(method,n,d,p)
    local ok,err=xpcall(function() V[method](n,d,p) end,debug.traceback)
    if not ok then
        if XR_AI.TelemetryLuaError then pcall(XR_AI.TelemetryLuaError,err,'server',nil,'XR Advanced AI visuals') end
        print('[XR AI] Visual '..method..' failed: '..tostring(err))
        if method~='Stop' then pcall(V.Stop,n,d) end
    end
    return ok
end
hook.Add('OnNPCKilled','XR_AI.VisualCleanup',function(n)
    local d=XR_AI.NPCs and XR_AI.NPCs[n]
    if d then V.Safe('Stop',n,d) end
    for medic,data in pairs(XR_AI.NPCs or {}) do
        if data.visualAction and data.visualAction.patient==n then V.Safe('Stop',medic,data) end
    end
end)

-- Diagnostic only; never forces a model sequence.
concommand.Add('xr_ai_sequences',function(ply)
    if not IsValid(ply) or not ply:IsAdmin() then return end
    local n=ply:GetEyeTrace().Entity
    if not IsValid(n) or not n:IsNPC() then return end
    print('[XR AI] Sequences: '..n:GetModel())
    for i,name in pairs(n:GetSequenceList()) do
        ply:PrintMessage(HUD_PRINTCONSOLE,tostring(i)..': '..tostring(name))
    end
    if XR_AI.TelemetryMedical and XR_AI.NPCs[n] then
        XR_AI.TelemetryMedical(n,XR_AI.NPCs[n],'sequence_list',n,{model=n:GetModel(),sequences=n:GetSequenceList()})
    end
end)
