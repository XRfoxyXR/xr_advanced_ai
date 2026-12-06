-- World-space treatment indication, independent from the debug inspector.
surface.CreateFont('XR_AI_MedicalMarker',{font='Tahoma',size=22,weight=700,extended=true})
local cv=CreateClientConVar('xr_ai_medical_markers','1',true,false)
hook.Add('HUDPaint','XR_AI.MedicalMarkers',function()
    if not cv:GetBool() then return end
    local ply=LocalPlayer()
    if not IsValid(ply) then return end
    for _,n in ipairs(ents.FindInSphere(ply:GetPos(),1400)) do
        if n:IsNPC() and (n:GetNW2Bool('XR_AI_Treating',false) or n:GetNW2Float('XR_AI_HealedUntil',0)>CurTime()) then
            local pos=n:WorldSpaceCenter()+Vector(0,0,50)
            local tr=util.TraceLine({start=ply:EyePos(),endpos=pos,filter={ply,n},mask=MASK_VISIBLE})
            if not tr.Hit then
                local s=pos:ToScreen()
                if s.visible then
                    local treating=n:GetNW2Bool('XR_AI_Treating',false)
                    draw.SimpleTextOutlined(treating and '+ Лечение' or '+ HP','XR_AI_MedicalMarker',s.x,s.y,Color(125,230,155),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER,1,color_black)
                end
            end
        end
    end
end)
