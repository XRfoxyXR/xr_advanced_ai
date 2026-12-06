local points,jobs,revision={},{},0
local enabled=CreateClientConVar('xr_ai_poi_markers','1',true,false)
net.Receive('XR_AI_POIList',function() points=net.ReadTable(); jobs=net.ReadTable(); revision=revision+1; XR_AI.POIPoints=points; XR_AI.POIJobs=jobs end)
local function active() local p=LocalPlayer(); return IsValid(p) and p:IsAdmin() and p:GetNW2Bool('XR_AI_ObserverActive',false) end
hook.Add('HUDPaint','XR_AI.POIMarkers',function()
 if not active() or not enabled:GetBool() or XR_AI.RTSActive then return end
 for _,pt in ipairs(points) do
  local v=Vector(pt.pos.x,pt.pos.y,pt.pos.z+24):ToScreen()
  if v.visible then draw.SimpleTextOutlined('◆ '..pt.name..' ['..pt.id..']','DermaDefaultBold',v.x,v.y,Color(110,225,170),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER,1,Color(0,0,0)) end
 end
end)
hook.Add('PopulateToolMenu','XR_AI.POIMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_POI','Точки интереса','','',function(panel)
  panel:ClearControls(); panel:Help('Для администратора в режиме наблюдателя. Наведи прицел на землю перед созданием точки. Точки живут до очистки карты.')
  local name=vgui.Create('DTextEntry',panel); name:SetText('Точка A'); panel:AddItem(name)
  local radius=vgui.Create('DNumSlider',panel); radius:SetText('Радиус'); radius:SetMin(96); radius:SetMax(1024); radius:SetDecimals(0); radius:SetValue(256); panel:AddItem(radius)
  local b=panel:Button('Создать точку под прицелом'); b.DoClick=function() RunConsoleCommand('xr_ai_poi','create',tostring(math.Round(radius:GetValue())),name:GetValue()) end
  panel:CheckBox('Маркеры точек','xr_ai_poi_markers')
  local list=vgui.Create('DListView',panel); list:SetTall(170); list:SetMultiSelect(false); list:AddColumn('ID'):SetFixedWidth(30); list:AddColumn('Название'); list:AddColumn('Радиус'):SetFixedWidth(52); panel:AddItem(list)
  local selected,last
  list.OnRowSelected=function(_,_,line) selected=line.pointID end
  local progress=vgui.Create('DLabel',panel); progress:SetDark(true); progress:SetWrap(true); progress:SetAutoStretchVertical(true); panel:AddItem(progress)
  list.Think=function(self)
   if not active() then if last~=-1 then self:Clear(); selected=nil; last=-1 end; progress:SetText('Требуется режим наблюдателя.'); return end
   if last==revision then return end; last=revision; self:Clear(); local found=false
   for _,pt in ipairs(points) do local line=self:AddLine(pt.id,pt.name,pt.radius); line.pointID=pt.id; if selected==pt.id then self:SelectItem(line); found=true end end
   if not found then selected=nil end
   local lines={}; for _,j in ipairs(jobs) do if j.point==selected then lines[#lines+1]=j.group..' '..j.kind..' '..j.inside..'/'..j.total..' '..j.status end end
   progress:SetText(#lines>0 and table.concat(lines,'\n') or 'Нет задач для точки.')
  end
  local del=panel:Button('Удалить выбранную точку'); del.DoClick=function() if selected then RunConsoleCommand('xr_ai_poi','delete',selected) end end
  local group=vgui.Create('DTextEntry',panel); group:SetText('Squad-1'); panel:AddItem(group)
  panel:Help('Укажи ID отряда из меню Наблюдатель. Сбор: все бойцы внутри радиуса. Исследование: назначенный исследователь вошёл в радиус. Это не оценка разведданных.')
  for _,v in ipairs({{'Переместиться к точке','move'},{'Сбор в точке','regroup'},{'Исследовать точку','investigate'}}) do local kind=v[2]; local btn=panel:Button(v[1]); btn.DoClick=function() if selected then RunConsoleCommand('xr_ai_poi','assign',group:GetValue(),selected,kind) end end end
  panel:Button('Обновить','xr_ai_poi','list')
 end)
end)
