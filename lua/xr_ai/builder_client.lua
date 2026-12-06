local rows={}
local mode="fixed"
local function open()
 if not LocalPlayer():IsAdmin() then return end
 local f=vgui.Create('DFrame'); f:SetSize(math.min(850,ScrW()-30),math.min(680,ScrH()-30)); f:Center(); f:SetTitle('XR Advanced AI — конструктор'); f:MakePopup()
 local bottom=vgui.Create('DPanel',f); bottom:Dock(BOTTOM); bottom:SetTall(106)
 local list=vgui.Create('DListView',f); list:Dock(FILL); list:SetMultiSelect(false)
 for _,v in ipairs({'Класс','Оружие','Специализация','Роль','Характер'}) do list:AddColumn(v) end
 local function refresh()
  list:Clear()
  for i,r in ipairs(rows) do local line=list:AddLine(XR_AI.BuilderByID[r.classID].name,r.weapon,r.spec,r.role,next(r.traits or {}) and 'Ручной' or 'Случайный'); line.rowIndex=i end
 end
 local function edit(index)
  local r=table.Copy(rows[index] or {classID='combine_soldier',weapon='weapon_smg1',spec='balanced',role='auto',traits={}})
  local d=vgui.Create('DFrame'); d:SetSize(430,470); d:Center(); d:SetTitle('Настройки бойца'); d:MakePopup()
  local form=vgui.Create('DScrollPanel',d); form:Dock(FILL)
  local function choose(label,items,key)
   local l=form:Add('DLabel'); l:Dock(TOP); l:SetText(label); l:SetTextColor(color_white)
   local c=form:Add('DComboBox'); c:Dock(TOP); c:SetTall(25)
   for _,v in ipairs(items) do c:AddChoice(v.name,v.id,v.id==r[key]) end
   c.OnSelect=function(_,_,_,v) r[key]=v end
  end
  choose('Класс',XR_AI.BuilderClasses,'classID'); choose('Оружие',XR_AI.BuilderWeapons,'weapon')
  local specs={{id='balanced',name='Сбалансированная случайная'},{id='random',name='Случайная'},{id='auto',name='По умолчанию класса'}}; for _,v in ipairs(XR_AI.Specializations) do specs[#specs+1]=v end
  choose('Специализация',specs,'spec'); choose('Командная роль',{{id='auto',name='Автоматически'},{id='commander',name='Командир'},{id='deputy',name='Заместитель'}},'role')
  local manual=form:Add('DCheckBoxLabel'); manual:Dock(TOP); manual:SetText('Ручные характеристики'); manual:SetValue(next(r.traits or {}) and 1 or 0)
  local vals={}
  for _,k in ipairs(XR_AI.BuilderTraits) do
   local s=form:Add('DNumSlider'); s:Dock(TOP); s:SetTall(28); s:SetText(k); s:SetMinMax(0,100); s:SetDecimals(0); s:SetValue((r.traits[k] or 0.5)*100); vals[k]=s
  end
  local b=vgui.Create('DButton',d); b:Dock(BOTTOM); b:SetText('Сохранить бойца'); b.DoClick=function()
   r.traits={}; if manual:GetChecked() then for k,s in pairs(vals) do r.traits[k]=s:GetValue()/100 end end
   rows[index]=r; refresh(); d:Close()
  end
 end
 local function button(parent,label,fn)
  local b=vgui.Create('DButton',parent); b:Dock(LEFT); b:SetWide(125); b:SetText(label); b.DoClick=fn
 end
 local modeBox=vgui.Create('DComboBox',bottom); modeBox:Dock(TOP); modeBox:SetTall(28)
 modeBox:AddChoice('Постоянный отряд','fixed',mode=='fixed'); modeBox:AddChoice('Динамический отряд','dynamic',mode=='dynamic')
 modeBox.OnSelect=function(_,_,_,v) mode=v end
 local a=vgui.Create('DPanel',bottom); a:Dock(TOP); a:SetTall(34)
 button(a,'Добавить',function() if #rows<12 then edit(#rows+1) end end)
 local function selected() local l=list:GetSelectedLine(); return l and list:GetLine(l).rowIndex end
 button(a,'Изменить',function() local i=selected(); if i then edit(i) end end)
 button(a,'Дублировать',function() local i=selected(); if i and #rows<12 then local r=table.Copy(rows[i]); r.role='auto'; rows[#rows+1]=r; refresh() end end)
 button(a,'Удалить',function() local i=selected(); if i then table.remove(rows,i); refresh() end end)
 local b=vgui.Create('DPanel',bottom); b:Dock(TOP); b:SetTall(34)
 button(b,'Сохранить шаблон',function() Derma_StringRequest('Шаблон','Имя (латиница, цифры, _ или -)','squad',function(name) if #name<=48 and name:match('^[%w_-]+$') then file.CreateDir('xr_ai/templates'); file.Write('xr_ai/templates/'..name..'.json',util.TableToJSON({rows=rows,mode=mode},true)) end end) end)
 button(b,'Загрузить шаблон',function() local m=DermaMenu(); for _,name in ipairs(file.Find('xr_ai/templates/*.json','DATA')) do local path=name; m:AddOption(path,function() local t=util.JSONToTable(file.Read('xr_ai/templates/'..path,'DATA') or '') local loadedMode=type(t)=='table' and t.mode or 'dynamic'; if type(t)=='table' and t.rows then t=t.rows end; local valid=(loadedMode=='fixed' or loadedMode=='dynamic') and type(t)=='table' and #t<=12; if valid then for _,r in ipairs(t) do if type(r)~='table' or not XR_AI.BuilderByID[r.classID or ''] or type(r.traits)~='table' or type(r.weapon)~='string' or type(r.spec)~='string' or type(r.role)~='string' then valid=false break end; for _,k in ipairs(XR_AI.BuilderTraits) do local v=r.traits[k]; if v~=nil and (type(v)~='number' or v<0 or v>1 or v~=v) then valid=false break end end end end; if valid then rows=t; mode=loadedMode; modeBox:ChooseOptionID(mode=="fixed" and 1 or 2); refresh() end end) end; m:Open() end)
 button(b,'Создать отряд',function() if #rows==0 then return end; local payload=util.TableToJSON({rows=rows,mode=mode}); if not payload or #payload>8000 then return end; f:Close(); net.Start('XR_AI_BuilderSpawn'); net.WriteString(payload); net.SendToServer() end)
 refresh()
end
hook.Add('PopulateToolMenu','XR_AI.BuilderMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_Builder','Конструктор NPC','','',function(panel)
  panel:ClearControls(); panel:Help('Наведи прицел на свободную землю перед открытием Q. До 12 NPC одного подразделения. Выбери постоянный или динамический режим. Роли обновляются при активном ИИ.'); local b=panel:Button('Открыть конструктор'); b.DoClick=open
 end)
end)
