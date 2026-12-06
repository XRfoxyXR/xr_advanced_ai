-- Pure game rules: no engine access, no combat logic.
local M={}
function M.Side(s) return s=='Combine' or s=='Resistance' end
function M.Step(p,a,b,dt)
 if p.kind~='flag' then return false end
 local side=a>0 and b==0 and 'Combine' or b>0 and a==0 and 'Resistance' or nil
 if not side or side==p.owner then p.progress=0; p.claim=nil; return false end
 if p.claim~=side then p.claim=side; p.progress=0 end
 p.progress=math.min(5,(p.progress or 0)+math.max(0,math.min(1,dt)))
 if p.progress>=5 then p.owner=side; p.claim=nil; p.progress=0; return true end
 return false
end
function M.Choose(points,side)
 if not M.Side(side) then return nil end
 local best
 for _,p in pairs(points) do if p.kind=='flag' and p.owner~=side and (not best or p.id<best.id) then best=p end end
 return best
end
return M
