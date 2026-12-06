-- Local destination validation, not a pathfinder. Source owns route planning.
function XR_AI.FindGround(npc,pos)
    local diag={requested={x=pos.x,y=pos.y,z=pos.z},attempts=0,noGround=0,blocked=0,steep=0}
    local mins,maxs=npc:OBBMins(),npc:OBBMaxs()
    local offsets={Vector(0,0,0)}
    for _,r in ipairs({48,96,160}) do
        for i=0,7 do local a=i*math.pi/4; offsets[#offsets+1]=Vector(math.cos(a)*r,math.sin(a)*r,0) end
    end
    for _,offset in ipairs(offsets) do
        local q=pos+offset
        diag.attempts=diag.attempts+1
        local tr=util.TraceLine({start=q+Vector(0,0,32),endpos=q-Vector(0,0,256),filter=npc,mask=MASK_NPCSOLID_BRUSHONLY})
        if not tr.Hit or tr.StartSolid or tr.AllSolid or tr.HitSky then diag.noGround=diag.noGround+1
        elseif tr.HitNormal.z<0.7 then diag.steep=diag.steep+1
        else
            local dest=tr.HitPos+Vector(0,0,2-mins.z)
            local hull=util.TraceHull({start=dest,endpos=dest+Vector(0,0,1),mins=mins,maxs=maxs,filter=npc,mask=MASK_NPCSOLID})
            if hull.Hit or hull.StartSolid or hull.AllSolid then diag.blocked=diag.blocked+1
            else
                diag.destination={x=dest.x,y=dest.y,z=dest.z}; diag.result="VALID"; return dest,diag
            end
        end
    end
    diag.result=diag.blocked>0 and "BLOCKED" or diag.steep>0 and "STEEP" or "NO_GROUND"
    return nil,diag
end
