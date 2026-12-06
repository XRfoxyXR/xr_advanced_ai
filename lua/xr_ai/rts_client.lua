-- World-space squad markers; commands are sent to the authoritative server.
local panel,menu,selected
local pace='auto'
local hits={}
local lastError, nextError= nil,0
local zoomUntil,zoomDirection=0,0
local speed=CreateClientConVar('xr_ai_rts_camera_speed','450',true,false)
local names={secure='Закрепиться',hold_here='Удержание',move='Перемещение',regroup='Сбор',investigate='Исследование',hold='Ожидание',auto='Автономно',IDLE='Ожидание',COMBAT='Бой',ALERT='Тревога',RECOVERY='Восстановление',REGROUP='Сбор',INVESTIGATE='Исследование',self='Ты',observer='Наблюдатель',player='Игрок'}
local function taskLabel(k) return names[k] or k or '-' end
local white=Color(240,245,250)
local dark=Color(15,22,28,235)
local green=Color(115,235,170)
local function active()
 local p=LocalPlayer(); return IsValid(p) and p:Alive() and p:IsAdmin() and p:GetNW2Bool('XR_AI_ObserverActive',false)
end
local function close()
 if IsValid(menu) then menu:Remove() end
 if IsValid(panel) then panel:Remove() end
 hook.Remove('HUDPaint','XR_AI.RTSMarkers'); panel=nil; menu=nil; selected=nil; zoomUntil=0; hits={}; XR_AI.RTSActive=false
end
local function row(id)
 for _,r in ipairs(XR_AI.ObserverRows or {}) do if r.id==id and r.pos then return r end end
end
local function project(v)
 if not v then return end
 local pos=Vector(v.x,v.y,v.z+32)
 local s=pos:ToScreen()
 if s.visible and (pos-LocalPlayer():EyePos()):Dot(LocalPlayer():EyeAngles():Forward())>0 and s.x>=0 and s.x<=ScrW() and s.y>=0 and s.y<=ScrH() then return s end
end
local function command(id,kind,point,dir)
 if not active() or not row(id) then return end
 net.Start('XR_AI_RTSCommand'); net.WriteString(id); net.WriteString(kind); net.WriteString(point or ''); net.WriteVector(dir or Vector(0,0,0)); net.WriteString(pace); net.SendToServer()
end
local function hit(x,y,kind)
 local best,dist=nil,math.huge
 for _,h in ipairs(hits) do
  if h.kind==kind and math.abs(x-h.x)<=h.w/2 and math.abs(y-h.y)<=h.h/2 then
   local d=(x-h.x)^2+(y-h.y)^2; if d<dist then best,dist=h,d end
  end
 end
 return best
end
local function toggle()
 if IsValid(panel) then close(); return end
 if not active() then chat.AddText(green,'[XR AI] Войди в режим наблюдателя (администратор).'); return end
 XR_AI.RTSActive=true; panel=vgui.Create('EditablePanel'); panel:SetPos(0,0); panel:SetSize(ScrW(),ScrH()); panel:MakePopup(); panel:SetKeyboardInputEnabled(false)
 local function paintMarkers()
  hits={}
  if selected and not row(selected) then selected=nil end
  for _,r in ipairs(XR_AI.ObserverRows or {}) do
   local s=project(r.pos); local t=project(r.target)
   if s and t then surface.SetDrawColor(r.faction=='Combine' and Color(100,175,250) or Color(250,175,100)); surface.DrawLine(s.x,s.y,t.x,t.y) end
  end
  for _,pt in ipairs(XR_AI.POIPoints or {}) do
   local s=project(pt.pos)
   if s then
    local label=pt.name..' ['..pt.id..']'; surface.SetFont('DermaLarge'); local tw=surface.GetTextSize(label); local bw=math.max(100,tw+22)
    draw.RoundedBox(5,s.x-bw/2,s.y-17,bw,34,dark); draw.SimpleText(label,'DermaLarge',s.x,s.y,green,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
    hits[#hits+1]={kind='point',id=pt.id,x=s.x,y=s.y,w=bw,h=34}
   end
  end
  for _,r in ipairs(XR_AI.ObserverRows or {}) do
   local s=project(r.pos)
   if s then
    local c=r.faction=='Combine' and Color(120,185,255) or Color(255,185,110)
    local label=r.id..' ['..r.count..']'; surface.SetFont('DermaLarge'); local tw=surface.GetTextSize(label); local bw=math.max(148,tw+24)
    draw.RoundedBox(5,s.x-bw/2,s.y-25,bw,50,dark)
    if selected==r.id then surface.SetDrawColor(green); surface.DrawOutlinedRect(s.x-bw/2,s.y-25,bw,50,2) end
    draw.SimpleText(label,'DermaLarge',s.x,s.y-9,c,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
    local progress=r.pace and (' / '..({auto='Авто',walk='Шаг',run='Бег'})[r.pace]) or ''
    for _,j in ipairs(XR_AI.POIJobs or {}) do if j.group==r.id then progress=progress..' '..j.inside..'/'..j.total; break end end
    draw.SimpleText(taskLabel(r.intent or r.task)..' / '..taskLabel(r.owner)..progress,'DermaDefaultBold',s.x,s.y+12,white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
    hits[#hits+1]={kind='group',id=r.id,x=s.x,y=s.y,w=bw,h=50}
   end
  end
 end
 hook.Add('HUDPaint','XR_AI.RTSMarkers',function()
  if not IsValid(panel) or not active() then return end
  local ok,err=xpcall(paintMarkers,debug.traceback)
  if not ok then
   hits={}
   if err~=lastError and RealTime()>=nextError then
    lastError=err; nextError=RealTime()+10
    ErrorNoHalt('[XR AI RTS] '..tostring(err)..'\n')
    net.Start('XR_AI_RTSError'); net.WriteString(tostring(err):sub(1,768)); net.SendToServer()
   end
  end
 end)
 panel.Paint=function(self,w,h)
  draw.RoundedBox(6,16,16,540,150,dark)
  draw.SimpleText('XR AI — командный режим','DermaLarge',28,25,green)
  draw.SimpleText('Отряд: '..(selected or 'не выбран'),'DermaDefaultBold',28,57,white)
  draw.SimpleText('ЛКМ: отряд | ПКМ: земля или точка интереса','DermaDefaultBold',28,75,white)
  draw.SimpleText('WASD: полёт | колесо: приблизить/отдалить','DermaDefaultBold',28,96,white)
  draw.SimpleText('F9 / кнопка справа — выход | Space/Ctrl: высота','DermaDefaultBold',28,117,white)
  draw.SimpleText('Темп приказа: '..({auto='Авто',walk='Шаг',run='Бег'})[pace],'DermaDefaultBold',28,138,white)
 end
 local exit=vgui.Create('DButton',panel); exit:SetText('Закрыть RTS'); exit:SetSize(125,32); exit:SetPos(ScrW()-145,20); exit.DoClick=close
 local picker=vgui.Create('DComboBox',panel); picker:SetSize(250,30); picker:SetPos(ScrW()-270,102); picker:SetValue('Выбрать отряд'); picker:SetSortItems(false)
 picker.OnSelect=function(_,_,_,id) if row(id) then selected=id end end
 local signature=''
 local function refreshPicker()
  local ids={}
  for _,r in ipairs(XR_AI.ObserverRows or {}) do if r.pos then ids[#ids+1]=r.id..':'..r.faction..':'..r.count end end
  local key=table.concat(ids,'|'); if key~=signature then
   signature=key; picker:Clear()
   for _,r in ipairs(XR_AI.ObserverRows or {}) do if r.pos then picker:AddChoice(r.id..' ['..r.count..'] '..(r.faction=='Combine' and 'Альянс' or 'Сопротивление'),r.id) end end
  end
  if not IsValid(picker.Menu) then picker:SetValue(selected or 'Выбрать отряд') end
 end
 local pacePicker=vgui.Create('DComboBox',panel); pacePicker:SetSize(250,30); pacePicker:SetPos(ScrW()-270,140); pacePicker:SetSortItems(false)
 pacePicker:AddChoice('Автоматический темп','auto'); pacePicker:AddChoice('Шаг','walk'); pacePicker:AddChoice('Бег','run'); pacePicker:SetValue(({auto='Автоматический темп',walk='Шаг',run='Бег'})[pace]); pacePicker.OnSelect=function(_,_,_,v) pace=v end
 local auto=vgui.Create('DButton',panel); auto:SetText('Автономность'); auto:SetSize(125,32); auto:SetPos(ScrW()-145,60); auto.DoClick=function() if selected then command(selected,'auto') end end
 panel.OnMousePressed=function(self,key)
  local x,y=gui.MousePos()
  if key==MOUSE_LEFT then local h=hit(x,y,'group'); selected=h and h.id or nil; return end
  if key~=MOUSE_RIGHT or not selected then return end
  local id=selected; local pt=hit(x,y,'point')
  local dir=gui.ScreenToVector(x,y)
  local point=pt and pt.id or nil
  if IsValid(menu) then menu:Remove() end
  menu=DermaMenu()
  menu:AddOption('Переместиться',function() command(id,'move',point,dir) end)
  menu:AddOption('Переместиться и закрепиться',function() command(id,'secure',point,dir) end)
  menu:AddOption('Собраться',function() command(id,'regroup',point,dir) end)
  menu:AddOption('Исследовать',function() command(id,'investigate',point,dir) end)
  menu:AddOption('Удерживать текущий район',function() command(id,'hold_here') end)
  menu:AddOption('Вернуть автономность',function() command(id,'auto') end)
  menu:Open()
 end
 panel.OnMouseWheeled=function(self,delta)
  zoomDirection=delta>0 and 1 or -1; zoomUntil=RealTime()+0.18; return true
 end
 panel.Think=function(self) if not active() or gui.IsGameUIVisible() then close(); return end; self:SetSize(ScrW(),ScrH()); exit:SetPos(ScrW()-145,20); auto:SetPos(ScrW()-145,60); picker:SetPos(ScrW()-270,102); pacePicker:SetPos(ScrW()-270,140); refreshPicker() end
end
concommand.Add('xr_ai_rts',toggle)
hook.Add('OnSpawnMenuOpen','XR_AI.RTSCloseQ',close)
hook.Add('OnContextMenuOpen','XR_AI.RTSCloseC',close)

-- Presentation and movement only; no clientside command authority or detached origin.
local hidden={CHudHealth=true,CHudBattery=true,CHudAmmo=true,CHudSecondaryAmmo=true,CHudCrosshair=true,CHudWeaponSelection=true}
hook.Add('HUDShouldDraw','XR_AI.RTSHUD',function(n) if XR_AI.RTSActive and active() and hidden[n] then return false end end)
hook.Add('PreDrawViewModel','XR_AI.RTSViewModel',function() if XR_AI.RTSActive and active() then return true end end)
hook.Add('CreateMove','XR_AI.RTSCamera',function(cmd)
 if not IsValid(panel) or not active() or gui.IsGameUIVisible() or IsValid(menu) or LocalPlayer():GetMoveType()~=MOVETYPE_NOCLIP then return end
 local v=math.Clamp(speed:GetFloat(),100,1000)
 local f=(input.IsKeyDown(KEY_W) and 1 or 0)-(input.IsKeyDown(KEY_S) and 1 or 0)
 local side=(input.IsKeyDown(KEY_D) and 1 or 0)-(input.IsKeyDown(KEY_A) and 1 or 0)
 local up=(input.IsKeyDown(KEY_SPACE) and 1 or 0)-(input.IsKeyDown(KEY_LCONTROL) and 1 or 0)
 local pitch=math.rad(cmd:GetViewAngles().p)
 local zoom=RealTime()<zoomUntil and zoomDirection or 0
 cmd:SetForwardMove(v*(f*math.cos(pitch)+zoom)); cmd:SetSideMove(v*side); cmd:SetUpMove(v*(up+f*math.sin(pitch)))
 cmd:RemoveKey(IN_ATTACK); cmd:RemoveKey(IN_ATTACK2)
end)
hook.Add('PostDrawTranslucentRenderables','XR_AI.RTSRadii',function(depth,sky)
 if depth or sky or not XR_AI.RTSActive or not active() then return end
 for _,pt in ipairs(XR_AI.POIPoints or {}) do
  local center=Vector(pt.pos.x,pt.pos.y,pt.pos.z+4)
  for i=0,47 do
   local a,b=i*math.pi/24,(i+1)*math.pi/24
   render.DrawLine(center+Vector(math.cos(a),math.sin(a),0)*pt.radius,center+Vector(math.cos(b),math.sin(b),0)*pt.radius,green,true)
  end
 end
end)
