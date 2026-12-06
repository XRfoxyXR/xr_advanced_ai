local T={}; XR_AI.TestSite=T
-- At most 33 candidates per anchor, with deterministic order for reproducible reports.
function T.Find(anchors,probe)
    local attempts=0
    for _,a in ipairs(anchors) do
        for _,radius in ipairs({0,256,512,768,1024}) do
            local count=radius==0 and 1 or 8
            for i=0,count-1 do
                local angle=i*math.pi/4
                local candidate=a+Vector(math.cos(angle)*radius,math.sin(angle)*radius,0)
                attempts=attempts+1
                local result=probe(candidate)
                if result then return result,attempts,candidate end
            end
        end
    end
    return nil,attempts
end
