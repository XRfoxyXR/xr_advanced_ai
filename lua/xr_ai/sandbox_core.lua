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
function M.Eligible(p,side)
 return p and p.kind=='flag' and M.Side(side) and p.owner~=side
end
-- Public game objectives only. Distance ranks destinations; it is not a path test.
function M.Choose(points,side,position,blocked,now,claims)
 if not M.Side(side) then return nil end
 local best,bestDistance,bestLoad
 for _,p in pairs(points) do
  if M.Eligible(p,side) and (not blocked or (blocked[p.id] or 0)<=(now or 0)) then
   local d=position and ((p.pos.x-position.x)^2+(p.pos.y-position.y)^2+(p.pos.z-position.z)^2) or 0
   local load=claims and (claims[p.id] or 0) or 0
   if not best or load<bestLoad or (load==bestLoad and (d<bestDistance or (d==bestDistance and p.id<best.id))) then best,bestDistance,bestLoad=p,d,load end
  end
 end
 return best
end
-- Count only live assignments from the current scenario and the same faction.
function M.ClaimCounts(points,groups,requester,side,epoch)
 local counts={}
 for _,g in pairs(groups) do
  local goal=g.gameGoal
  if g~=requester and goal and goal.side==side and goal.epoch==epoch and M.Eligible(points[goal.id],side) then
   counts[goal.id]=(counts[goal.id] or 0)+1
  end
 end
 return counts
end
function M.UpdateGoal(points,side,goal,position,now,failed,claims)
 goal=goal or {blocked={}}
 for id,untilTime in pairs(goal.blocked) do if now>=untilTime then goal.blocked[id]=nil end end
 local current=goal.id and points[goal.id]
 local reason
 if current and current.owner==side then reason='CAPTURED'
 elseif goal.id and not M.Eligible(current,side) then reason='INVALID'
 elseif current and failed then goal.blocked[current.id]=now+45; reason='UNREACHABLE' end
 if reason then goal.id=nil end
 if not goal.id then
  local nextPoint=M.Choose(points,side,position,goal.blocked,now,claims)
  goal.id=nextPoint and nextPoint.id or nil
 end
 return goal,goal.id and points[goal.id] or nil,reason
end
-- A generic game flag takes precedence over routine collection/recovery, not combat or manual orders.
function M.UseGoal(state,reason,hasAuthority,point)
 return not hasAuthority and point~=nil and (state=='IDLE' or state=='RECOVERY' or (state=='REGROUP' and reason=='SPREAD'))
end
return M
