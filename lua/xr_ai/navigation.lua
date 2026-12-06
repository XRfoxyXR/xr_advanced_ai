-- Local destination validation, not a pathfinder. Source owns route planning.
function XR_AI.FindGround(npc,pos,data,now)
    local diag={requested={x=pos.x,y=pos.y,z=pos.z},attempts=0,noGround=0,blocked=0,steep=0,reserved=0}
    local mins,maxs=npc:OBBMins(),npc:OBBMaxs()
    local offsets={Vector(0,0,0)}
    for _,r in ipairs({48,96,160}) do
        for i=0,7 do local a=i*math.pi/4; offsets[#offsets+1]=Vector(math.cos(a)*r,math.sin(a)*r,0) end
    end
    local function validate(q,remembered)

        diag.attempts=diag.attempts+1
        local tr=util.TraceLine({start=q+Vector(0,0,32),endpos=q-Vector(0,0,256),filter=npc,mask=MASK_NPCSOLID_BRUSHONLY})
        if not tr.Hit or tr.StartSolid or tr.AllSolid or tr.HitSky then diag.noGround=diag.noGround+1
        elseif tr.HitNormal.z<0.7 then diag.steep=diag.steep+1
        else
            local dest=tr.HitPos+Vector(0,0,2-mins.z)
            if remembered and (math.abs(dest.z-pos.z)>48 or dest:DistToSqr(pos)>160^2) then return nil end
            local hull=util.TraceHull({start=dest,endpos=dest+Vector(0,0,1),mins=mins,maxs=maxs,filter=npc,mask=MASK_NPCSOLID})
            if hull.Hit or hull.StartSolid or hull.AllSolid then diag.blocked=diag.blocked+1
            else
                if not XR_AI.PositionReservation.Available(npc,data,dest,now or XR_AI.Now()) then diag.reserved=diag.reserved+1; return nil end
                diag.destination={x=dest.x,y=dest.y,z=dest.z}; diag.result="VALID"; return dest
            end
        end
    end
    local dest=validate(pos,false)
    if dest then diag.selection="requested"; return dest,diag end
    local candidates=XR_AI.SpatialSelection.Candidates(data,pos,now or XR_AI.Now())
    diag.memoryCandidates=#candidates
    for _,candidate in ipairs(candidates) do
        dest=validate(candidate.record.pos,true)
        if dest then
            diag.selection="memory"; diag.memorySource=candidate.record.source; diag.memoryQuality=candidate.quality
            return dest,diag
        end
    end
    for i=2,#offsets do
        dest=validate(pos+offsets[i],false)
        if dest then diag.selection="fallback"; return dest,diag end
    end
    diag.selection="none"
    diag.result=diag.reserved>0 and "RESERVED" or diag.blocked>0 and "BLOCKED" or diag.steep>0 and "STEEP" or "NO_GROUND"
    return nil,diag
end
