util.AddNetworkString('XR_AI_BuilderSpawn')
local last={}
local serial=0
local function validate(rows)
 if type(rows)~='table' or #rows<1 or #rows>12 then return nil,'Нужно от 1 до 12 NPC.' end
 local result, faction, roles={},nil,{}
 for _,r in ipairs(rows) do
  if type(r)~='table' then return nil,'Некорректная строка.' end
  local c=XR_AI.BuilderByID[r.classID or '']
  if not c or (faction and faction~=c.faction) then return nil,'Один отряд — одно подразделение.' end
  faction=c.faction
  local weapon=r.weapon
  local allowed=(weapon=='weapon_smg1' or weapon=='weapon_pistol' or (c.faction~='police' and (weapon=='weapon_ar2' or weapon=='weapon_shotgun')) or (c.faction=='police' and weapon=='weapon_stunstick'))
  if not allowed then return nil,'Оружие несовместимо с классом.' end
  local spec=r.spec
  if spec~='auto' and spec~='random' and spec~='balanced' and not XR_AI.SpecializationByID[spec or ''] then return nil,'Неизвестная специализация.' end
  local role=r.role
  if role~='auto' and role~='commander' and role~='deputy' then return nil,'Неизвестная роль.' end
  if role~='auto' and roles[role] then return nil,'Ручная роль должна быть уникальна.' end
  roles[role]=true
  local traits={}
  if r.traits~=nil and type(r.traits)~='table' then return nil,'Некорректные характеристики.' end
  for _,k in ipairs(XR_AI.BuilderTraits) do
   local v=r.traits and r.traits[k]
   if v~=nil then if type(v)~='number' or v~=v or v<0 or v>1 then return nil,'Характеристики: 0–1.' end; traits[k]=v end
  end
  result[#result+1]={classID=c.id,weapon=weapon,spec=spec,role=role,traits=traits}
 end
 return result
end
XR_AI.ValidateBuilder=validate
net.Receive('XR_AI_BuilderSpawn',function(len,ply)
 if not IsValid(ply) or not ply:IsAdmin() or len>65536 then return end
 if (last[ply] or 0)>RealTime() then return end
 last[ply]=RealTime()+2
 local function msg(s) ply:ChatPrint('[XR AI] '..s) end
 local payload=util.JSONToTable(net.ReadString()) or {}
 if type(payload)~='table' then msg('Некорректный запрос.') return end
 local mode=payload.mode or 'dynamic'
 if mode~='fixed' and mode~='dynamic' then msg('Неизвестный режим отряда.') return end
 local rows,err=validate(payload.rows or payload)
 if not rows then msg(err) return end
 local tr=ply:GetEyeTrace()
 if not tr.Hit or tr.HitSky or tr.HitPos:DistToSqr(ply:GetPos())>1500^2 then msg('Укажи землю в пределах 1500 units.') return end
 local positions={}
 for i=1,#rows do
  local offset=Vector(((i-1)%4-(math.min(#rows,4)-1)/2)*82,math.floor((i-1)/4)*82,0)
  local p=tr.HitPos+offset
  local ground=util.TraceLine({start=p+Vector(0,0,96),endpos=p-Vector(0,0,128),mask=MASK_NPCSOLID,filter=ply})
  if not ground.Hit or not ground.HitWorld or ground.HitNormal.z<0.7 then msg('Нет подходящей площадки.') return end
  p=ground.HitPos+Vector(0,0,2)
  local hull=util.TraceHull({start=p,endpos=p,mins=Vector(-17,-17,0),maxs=Vector(17,17,74),mask=MASK_NPCSOLID})
  if hull.Hit or hull.StartSolid then msg('Площадка занята.') return end
  positions[i]=p
 end
 serial=serial+1
 local batch='builder-'..serial
 local fixed=mode=='fixed' and XR_AI.NewFixedSquadID() or nil
 local spawned={}
 local resolved=XR_AI.BalancedSpecializations(rows)
 local ok,e=pcall(function()
  for i,r in ipairs(rows) do
   local c=XR_AI.BuilderByID[r.classID]
   local n=ents.Create(c.class)
   if not IsValid(n) then error('ents.Create failed') end
   spawned[#spawned+1]=n
   n:SetPos(positions[i]); n:SetAngles(Angle(0,ply:EyeAngles().y,0))
   if c.model then n:SetModel(c.model) end
   if c.class=='npc_citizen' then n:SetKeyValue('citizentype','3'); if c.id=='rebel_medic' then n:SetKeyValue('spawnflags',tostring(SF_CITIZEN_MEDIC or 131072)) end end
   n:SetKeyValue('additionalequipment',r.weapon)
   n:Spawn(); n:Activate()
   if not IsValid(n) then error('NPC removed on spawn') end
   XR_AI.Register(n,false)
   local d=XR_AI.NPCs[n]
   if not d or d.classID~=r.classID then error('Class registration mismatch: '..r.classID) end
   for k,v in pairs(r.traits) do d.personality[k]=v end
   d.commandPreference=r.role~='auto' and r.role or nil
   d.builderBatch=batch
   if fixed then XR_AI.SetFixedSquad(n,fixed,"builder") end
   XR_AI.SetSpecialization(n,(r.spec=="balanced" or r.spec=="random") and resolved[i] or r.spec,(r.spec=="balanced" or r.spec=="random") and r.spec or nil)
   if XR_AI.TelemetryBuilder then XR_AI.TelemetryBuilder(n,d,batch,r) end
  end
 end)
 if not ok then for _,n in ipairs(spawned) do if IsValid(n) then n:Remove() end end; msg('Создание отменено: '..tostring(e)); return end
 undo.Create('XR AI squad')
 for _,n in ipairs(spawned) do undo.AddEntity(n); ply:AddCleanup('npcs',n) end
 undo.SetPlayer(ply); undo.Finish()
 msg('Создано NPC: '..#spawned..(fixed and (' | '..fixed) or ' | динамический режим')..'. Роли обновятся при активном ИИ.')
end)
hook.Add('PlayerDisconnected','XR_AI.BuilderCleanup',function(p) last[p]=nil end)
