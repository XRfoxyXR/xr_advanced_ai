-- Portable task selection. Input is a bounded list of directly observed game areas.
local N={Limit=32,TTL=120}
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
function N.New(brain,curiosity)
 return {brain=brain,curiosity=clamp(curiosity or .5,0,1),memory={},completed=0,failed=0,cancelled=0,next=0,phase='IDLE'}
end
function N.Prune(s,now)
 for k,v in pairs(s.memory) do if now-v.time>=N.TTL then s.memory[k]=nil end end
end
function N.Remember(s,key,result,now)
 if not key then return end
 s.memory[key]={result=result,time=now}
 local count,oldest,oldkey=0,math.huge,nil
 for k,v in pairs(s.memory) do count=count+1; if k~=key and (v.time<oldest or (v.time==oldest and (not oldkey or k<oldkey))) then oldest,oldkey=v.time,k end end
 if count>N.Limit and oldkey then s.memory[oldkey]=nil end
end
function N.Select(s,rows,now)
 N.Prune(s,now)
 local best,score
 for _,r in ipairs(rows) do
  if r.visible and r.distance>=100 and r.distance<=550 and not s.memory[r.key] then
   local q=1-math.abs(r.distance-(180+s.curiosity*230))/550
   if not best or q>score or (q==score and r.key<best.key) then best,score=r,q end
  end
 end
 return best
end
function N.Start(s,core,kind,key,pos,now)
 s.task={kind=kind,key=key,pos=pos,started=now,deadline=now+35,phase='TRAVEL'}
 s.phase='TRAVEL'; core.Plan(s.brain,kind=='AUTO' and 'EXPLORE' or 'REGROUP',kind=='AUTO' and 'EXPLORE' or 'SQUAD',key,now)
 return s.task
end
function N.Arrive(s,now)
 if not s.task or s.task.phase~='TRAVEL' then return false end
 s.task.phase='OBSERVE'; s.task.untilTime=now+2; s.task.deadline=now+7; s.phase='OBSERVE'; return true
end
function N.Finish(s,core,result,now,learn)
 local t=s.task; if not t then return false end
 if result=='DONE' then s.completed=s.completed+1 elseif result=='FAILED' then s.failed=s.failed+1 else s.cancelled=s.cancelled+1 end
 if t.kind=='AUTO' then
  if result=='DONE' or result=='FAILED' then N.Remember(s,t.key,result,now) end
  core.Record(s.brain,'EXPLORE',result=='DONE' and 'EXPLORE_DONE' or result=='FAILED' and 'EXPLORE_FAILED' or 'INTERRUPTED',now,learn)
 else core.Record(s.brain,'REGROUP',result=='DONE' and 'ARRIVED' or result=='FAILED' and 'TIMEOUT' or 'INTERRUPTED',now,false) end
 local e=s.brain.experience.EXPLORE
 s.next=now+clamp(7-s.curiosity*3-(learn and e and e.count>=2 and e.value*2 or 0),3,10)
 s.phase=result; s.last=result; s.task=nil; return true
end
return N
