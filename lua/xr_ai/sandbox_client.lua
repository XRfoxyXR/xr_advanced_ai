local running,score,rows=false,{},{}
local markers=CreateClientConVar('xr_ai_sandbox_markers','1',true,false)
local function allowed() local p=LocalPlayer(); return IsValid(p) and p:IsAdmin() and p:GetNW2Bool('XR_AI_ObserverActive',false) end
local sides={Combine='Альянс',Resistance='Сопротивление',neutral='Нейтральная'}
local colors={Combine=Color(110,170,255),Resistance=Color(255,155,100),neutral=Color(210,210,210)}
net.Receive('XR_AI_SandboxState',function() running=net.ReadBool(); score=net.ReadTable(); rows=net.ReadTable() end)
hook.Add('HUDPaint','XR_AI.SandboxMarkers',function()
 if not allowed() or not markers:GetBool() or #rows==0 then return end
 local p=LocalPlayer()
 draw.SimpleTextOutlined('XR: '..(score.Combine or 0)..' : '..(score.Resistance or 0)..(running and '' or ' (стоп)'), 'DermaDefaultBold',ScrW()/2,42,Color(235,235,235),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER,1,Color(0,0,0))
 for _,r in ipairs(rows) do
  local v=Vector(r.pos.x,r.pos.y,r.pos.z+40)
  if v:DistToSqr(p:GetPos())<6000^2 and (v-p:EyePos()):Dot(p:EyeAngles():Forward())>0 then
   local q=v:ToScreen(); if q.visible and q.x>=0 and q.x<=ScrW() and q.y>=0 and q.y<=ScrH() then
    local status=r.kind=='base' and 'База' or ('Флаг '..(sides[r.owner] or '?')..((r.progress or 0)>0 and (' '..r.progress..'/5') or ''))
    draw.SimpleTextOutlined(r.name..' ['..r.id..']', 'DermaDefaultBold',q.x,q.y,colors[r.owner] or colors.neutral,TEXT_ALIGN_CENTER,TEXT_ALIGN_BOTTOM,1,Color(0,0,0))
    draw.SimpleTextOutlined(status,'DermaDefault',q.x,q.y,Color(235,235,235),TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP,1,Color(0,0,0))
   end
  end
 end
end)
hook.Add('PopulateToolMenu','XR_AI.SandboxMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_Sandbox','Игровая песочница','','',function(panel)
  panel:ClearControls(); panel:Help('Администратор-наблюдатель. Наведи прицел на пол; создавай объекты при остановленной игре. Базы пока только маркеры. Флаги захватываются NPC.')
  local name=vgui.Create('DTextEntry',panel); name:SetText(''); panel:AddItem(name)
  local radius=vgui.Create('DNumSlider',panel); radius:SetText('Радиус'); radius:SetMin(192); radius:SetMax(512); radius:SetDecimals(0); radius:SetValue(256); panel:AddItem(radius)
  local kind,side='flag','neutral'
  local choices={{'Нейтральный флаг','flag','neutral'},{'База Альянса','base','Combine'},{'База Сопротивления','base','Resistance'}}
  local object=vgui.Create('DComboBox',panel); object:SetSortItems(false)
  for i,v in ipairs(choices) do object:AddChoice(v[1],i) end
  object:ChooseOptionID(1); object.OnSelect=function(_,_,_,i) kind,side=choices[i][2],choices[i][3] end; panel:AddItem(object)
  panel:Button('Создать объект').DoClick=function() RunConsoleCommand('xr_ai_sandbox','create',kind,side,tostring(math.Round(radius:GetValue())),name:GetValue()) end
  panel:Button('Запустить','xr_ai_sandbox','start'); panel:Button('Остановить','xr_ai_sandbox','stop'); panel:Button('Сбросить счёт и флаги','xr_ai_sandbox','reset')
  local id=vgui.Create('DTextEntry',panel); id:SetPlaceholderText('ID объекта'); panel:AddItem(id)
  local b=panel:Button('Удалить объект'); b.DoClick=function() RunConsoleCommand('xr_ai_sandbox','delete',id:GetValue()) end
  local label=vgui.Create('DLabel',panel); label:SetDark(true); label:SetWrap(true); label:SetAutoStretchVertical(true); panel:AddItem(label)
  label.Think=function(self) local lines={running and 'Симуляция запущена' or 'Симуляция остановлена'}; if allowed() then for _,r in ipairs(rows) do lines[#lines+1]=r.id..' '..r.name..' — '..(sides[r.owner] or '?') end end; self:SetText(table.concat(lines,'\n')) end
 end)
end)
