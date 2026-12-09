local settings, controls = {}, {}
local syncing=false
local function request()
    net.Start("XR_AI_SettingsRequest") net.SendToServer()
end
local function change(name,value)
    if syncing or not LocalPlayer():IsAdmin() then return end
    net.Start("XR_AI_SettingsSet") net.WriteString(name)
    if name~="reset" then net.WriteFloat(value) end
    net.SendToServer()
end
net.Receive("XR_AI_SettingsState",function()
    settings=net.ReadTable()
    syncing=true
    for name,ctrl in pairs(controls) do
        if IsValid(ctrl) and settings[name]~=nil then
            if name=="xr_ai_difficulty" then ctrl:ChooseOptionID(settings[name]) else ctrl:SetValue(settings[name]) end
        end
    end
    syncing=false
end)
local function checkbox(panel,label,name)
    local c=vgui.Create("DCheckBoxLabel",panel)
    c:SetText(label) c:SetDark(true) c:SetValue(settings[name] or 1) c:SizeToContents()
    c.OnChange=function(_,v) change(name,v and 1 or 0) end
    panel:AddItem(c) controls[name]=c
end
local function slider(panel,label,name,lo,hi)
    local c=vgui.Create("DNumSlider",panel)
    c:SetText(label) c:SetDark(true) c:SetMinMax(lo,hi) c:SetDecimals(0) c:SetValue(settings[name] or (name=="xr_ai_move_layout" and 2 or 100))
    c.OnValueChanged=function(_,v)
        if syncing then return end
        timer.Create("XR_AI.Menu."..name,0.25,1,function() change(name,math.floor(v+0.5)) end)
    end
    panel:AddItem(c) controls[name]=c
end
hook.Add("AddToolMenuCategories","XR_AI.Category",function()
    spawnmenu.AddToolCategory("Utilities","XR_AI","XR Advanced AI")
end)
hook.Add("PopulateToolMenu","XR_AI.Menu",function()
    spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_Main","Настройки","","",function(panel)
        panel:ClearControls()
        if not LocalPlayer():IsAdmin() then panel:Help("Настройки сервера доступны администраторам.") return end
        panel:Help("XR Advanced AI v0.11.3 — настройки сервера")
        panel:CheckBox("Метки лечения NPC", "xr_ai_medical_markers")
        for _,item in ipairs({{"Включить ИИ","enabled"},{"Инспектор NPC","debug"},{"Журнал событий","log"},{"Управление NPC","control"},{"Группы и отряды","groups"},{"Социальный интеллект","social"},{"Задачи отрядов","squad_tasks"},{"Устойчивые задачи NPC","persistent_tasks"},{"Тактическая оценка","tactical"},{"Сообщения о контакте","contact_reports"},{"Ядро агента","agent"},{"Адаптация исследования","agent_learning"},{"Самостоятельное изучение карты","exploration"},{"Случайные специализации при появлении","random_specialization"}}) do
            checkbox(panel,item[1],"xr_ai_"..item[2])
        end
        panel:Help("Построение при свободном приказе MOVE: 0 — прежнее, 1 — линия, 2 — сетка")
        slider(panel,"Построение перемещения","xr_ai_move_layout",0,2)
        panel:Help("Сложность: меняет параметры восприятия, памяти и частоты анализа. Боевой ИИ Source пока не заменён.")
        local combo=vgui.Create("DComboBox",panel)
        for i,label in ipairs({"Лёгкая","Обычная","Сложная","Экспертная","Максимальная","Пользовательская"}) do combo:AddChoice(label,i) end
        combo:ChooseOptionID(settings.xr_ai_difficulty or 2)
        combo.OnSelect=function(_,_,_,v) change("xr_ai_difficulty",v) end
        panel:AddItem(combo) controls.xr_ai_difficulty=combo
        panel:Help("Ручные параметры: изменение включает пользовательский профиль.")
        for _,item in ipairs({{"Зрение, %","sight"},{"Память, %","memory"},{"Частота анализа, %","reaction"},{"Слух, %","hearing"}}) do slider(panel,item[1],"xr_ai_custom_"..item[2],50,175) end
        panel:Help("Множители подразделений (все уровни сложности)")
        slider(panel,"Альянс, %","xr_ai_scale_combine",50,150)
        slider(panel,"Метрокопы, %","xr_ai_scale_metropolice",50,150)
        slider(panel,"Повстанцы, %","xr_ai_scale_rebel",50,150)
        panel:Help("Инспектор: 0 — выкл., 1 — компактный, 2 — подробный")
        panel:NumSlider("Режим инспектора","xr_ai_inspector_mode",0,2,0)
        panel:CheckBox("Компактные мысли NPC", "xr_ai_agent_hud")
        panel:NumSlider("Размер мыслей", "xr_ai_agent_hud_size",10,20,0)
        panel:Button("Статус системы","xr_ai_status")
        panel:Button("Дамп NPC под прицелом","xr_ai_dump")
        local refresh=panel:Button("Обновить настройки") refresh.DoClick=request
        local random=panel:Button("Случайная специализация NPC под прицелом")
        random.DoClick=function() RunConsoleCommand("xr_ai_specialization","random") end
        local reset=panel:Button("Восстановить настройки")
        reset.DoClick=function()
            Derma_Query("Сбросить параметры XR AI?","XR Advanced AI","Да",function() change("reset",0); RunConsoleCommand("xr_ai_inspector_mode","2") end,"Отмена")
        end
        request()
    end)
end)

hook.Add("PopulateToolMenu","XR_AI.SpecializationMenu",function()
    spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_Specializations","Специализации","","",function(panel)
        panel:ClearControls()
        if not LocalPlayer():IsAdmin() then panel:Help("Только для администратора.") return end
        panel:Help("Наведи прицел на NPC, открой Q и выбери специализацию. Назначение не меняет класс, оружие, здоровье или способности.")
        local selected="generalist"
        local combo=vgui.Create("DComboBox",panel)
        for _,v in ipairs(XR_AI.Specializations) do combo:AddChoice(v.name,v.id) end
        combo:ChooseOptionID(1)
        combo.OnSelect=function(_,_,_,id) selected=id end
        panel:AddItem(combo)
        local apply=panel:Button("Назначить NPC под прицелом")
        apply.DoClick=function() RunConsoleCommand("xr_ai_specialization",selected) end
        local reset=panel:Button("Вернуть специализацию по умолчанию")
        reset.DoClick=function() RunConsoleCommand("xr_ai_specialization","auto") end
        panel:Help("Случайная специализация назначается один раз при появлении. Ручное назначение сохраняется; штатный медик при случайном выборе остаётся медиком. Некоторые специализации пока не имеют отдельных способностей.")
    end)
end)

hook.Add("PopulateToolMenu","XR_AI.LeadershipMenu",function()
    spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_Leadership","Командование","","",function(panel)
        panel:ClearControls()
        if not LocalPlayer():IsAdmin() then panel:Help("Только для администратора.") return end
        panel:Help("Наведи прицел на NPC. Роли обновляются при активном ИИ. Назначение — предпочтение, не приказ.")
        for _,v in ipairs({{"Назначить командиром","commander"},{"Назначить заместителем","deputy"},{"Автоматический выбор","auto"}}) do
            local role=v[2]
            local b=panel:Button(v[1]); b.DoClick=function() RunConsoleCommand("xr_ai_command_role",role) end
        end
    end)
end)

hook.Add("PopulateToolMenu","XR_AI.FixedSquadMenu",function()
 spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_FixedSquads","Постоянные отряды","","",function(panel)
  panel:ClearControls()
  if not LocalPlayer():IsAdmin() then panel:Help("Только для администратора.") return end
  panel:Help("Наведи прицел на NPC. Закрепи его группу или выбери существующий постоянный отряд, затем присоединяй других бойцов. Исключённый NPC возвращается в динамический режим.")
  for _,v in ipairs({{"Закрепить группу","lock"},{"Выбрать отряд","select"},{"Присоединить NPC","join"},{"Исключить NPC","leave"}}) do
   local op=v[2]; local b=panel:Button(v[1]); b.DoClick=function() RunConsoleCommand("xr_ai_squad_membership",op) end
  end
 end)
end)


hook.Add("PopulateToolMenu","XR_AI.PlayerFactionMenu",function()
    spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_PlayerFaction","Фракция игрока","","",function(panel)
        panel:ClearControls()
        panel:Help("Выбери свою сторону. Метрокопы относятся к Альянсу. Наблюдатель нейтрален только для поддерживаемых NPC, не бессмертен. Для вступления используй раздел Мой отряд.")
        local status=vgui.Create("DLabel",panel)
        status:SetDark(true); status:SetTall(24)
        local names={default="Стандартные отношения",combine="Альянс",rebel="Сопротивление",observer="Наблюдатель"}
        status.Think=function(self) if IsValid(LocalPlayer()) then self:SetText("Текущая сторона: "..(names[LocalPlayer():GetNW2String("XR_AI_Faction","default")] or "?")) end end
        panel:AddItem(status)
        for _,id in ipairs({"combine","rebel","observer","default"}) do
            local choice=id
            local b=panel:Button(names[id]); b.DoClick=function() RunConsoleCommand("xr_ai_player_faction",choice) end
        end
    end)
end)

local playerSquadInfo={}
local playerSquadRevision=0
net.Receive('XR_AI_PlayerSquadInfo',function() playerSquadInfo=net.ReadTable(); playerSquadRevision=playerSquadRevision+1 end)
hook.Add('PopulateToolMenu','XR_AI.PlayerSquadMenu',function()
    spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_PlayerSquad','Мой отряд','','',function(panel)
        panel:ClearControls()
        panel:Help('Выбери фракцию, подойди к союзному NPC постоянного отряда и наведи прицел. Динамическую группу сначала закрепи через меню администратора.')
        panel:Button('Вступить в отряд NPC','xr_ai_player_squad','join')
        panel:Button('Покинуть отряд','xr_ai_player_squad','leave')
        local status=vgui.Create('DLabel',panel)
        status:SetDark(true); status:SetWrap(true); status:SetAutoStretchVertical(true)
        status:SetText('Вне отряда'); panel:AddItem(status)
        local list=vgui.Create('DListView',panel)
        list:SetTall(240); list:SetMultiSelect(false)
        list:AddColumn('NPC'):SetFixedWidth(40); list:AddColumn('Роль'):SetFixedWidth(65); list:AddColumn('Спец.')
        panel:AddItem(list)
        local last
        local roles={commander='Командир',deputy='Зам.',member='Боец',independent='—'}
        list.Think=function(self)
            local p=LocalPlayer(); if not IsValid(p) then return end
            if playerSquadRevision==last then return end; last=playerSquadRevision; self:Clear()
            local s=playerSquadInfo
            if not s or not s.members then status:SetText('Вне отряда'); return end
            status:SetText(s.id..(s.playerCommand and (' | Командир-игрок #'..s.playerCommand.player) or '')..' | NPC: '..#s.members..' | Игроков: '..#s.players..' | Рядом NPC: '..s.near)
            for _,m in ipairs(s.members) do
                local spec=XR_AI.SpecializationByID and XR_AI.SpecializationByID[m.specialization]
                local line=self:AddLine('#'..m.id,roles[m.role] or m.role,spec and spec.name or m.specialization); line:SetTooltip(spec and spec.name or m.specialization)
            end
        end
        panel:Help('Командование доступно в разделе Управление отрядом. ИИ не управляет персонажем. Членство сохраняется при удалении и возрождении; смена фракции или исчезновение всех NPC завершает членство.')
    end)
end)

hook.Add('PopulateToolMenu','XR_AI.PlayerCommandMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_PlayerCommand','Управление отрядом','','',function(panel)
  panel:ClearControls(); panel:Help('Вступи в постоянный отряд. NPC-командир остаётся полевым помощником. Бой и лечение имеют приоритет.')
  local status=vgui.Create('DLabel',panel); status:SetDark(true); status:SetTall(24); panel:AddItem(status)
  status.Think=function(self) if IsValid(LocalPlayer()) then self:SetText(LocalPlayer():GetNW2Bool('XR_AI_PlayerCommander',false) and 'Ты командуешь отрядом' or 'Ты не командир') end end
  for _,v in ipairs({{'Принять командование','claim'},{'Передать командование NPC','release'},{'Автономные решения','auto'},{'Собраться возле меня','regroup'},{'Наблюдать / ожидать','hold'},{'Исследовать точку под прицелом','investigate'}}) do
   local op=v[2]; local b=panel:Button(v[1]); b.DoClick=function() RunConsoleCommand('xr_ai_player_command',op) end
  end
 end)
end)

local observerRows,observerRev={},0
net.Receive('XR_AI_ObserverList',function() observerRows=net.ReadTable(); observerRev=observerRev+1; XR_AI.ObserverRows=observerRows end)
hook.Add('PopulateToolMenu','XR_AI.ObserverMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_Observer','Наблюдатель','','',function(panel)
  panel:ClearControls(); panel:Help('Свободный полёт WASD, прыжок и приседание. Выход возвращает к исходной позиции. Управление отрядами — только администраторам.')
  panel:Button('Войти в режим наблюдателя','xr_ai_observer','enter')
  panel:Button('Режиссёр (инструменты и E)','xr_ai_observer','mode','director')
  panel:Button('Пассивный наблюдатель','xr_ai_observer','mode','spectator')
  panel:Help('Режиссёр: права администратора, обычные ограничения Sandbox сохраняются. Закрой RTS (F9) для использования инструментов.')
  panel:Button('Выйти из режима наблюдателя','xr_ai_observer','exit')
  panel:Help('Командный режим: bind F9 xr_ai_rts — закрой Q и нажми F9.')
  local selected,last
  local list=vgui.Create('DListView',panel); list:SetTall(240); list:SetMultiSelect(false)
  list:AddColumn('Отряд'); list:AddColumn('Сторона'); list:AddColumn('NPC'):SetFixedWidth(30); list:AddColumn('Задача'); panel:AddItem(list)
  local status=vgui.Create('DLabel',panel); status:SetDark(true); status:SetWrap(true); status:SetAutoStretchVertical(true); panel:AddItem(status)
  list.OnRowSelected=function(_,_,line) selected=line.groupID end
  list.Think=function(self)
   local p=LocalPlayer(); if not IsValid(p) then return end
   if not p:GetNW2Bool('XR_AI_ObserverActive',false) then if last~=-1 then self:Clear(); selected=nil; last=-1 end; status:SetText('Режим выключен'); return end
   if last~=observerRev then
    last=observerRev; self:Clear(); local found=false
    for _,r in ipairs(observerRows) do
     local line=self:AddLine(r.id,r.faction,r.count,r.task); line.groupID=r.id; line:SetTooltip(r.mode..' / '..r.owner)
     if selected==r.id then self:SelectItem(line); found=true end
    end
    if not found then selected=nil end
   end
   status:SetText('Выбран: '..(selected or '—'))
  end
  for _,v in ipairs({{'Сбор в точке под прицелом','regroup'},{'Исследовать точку под прицелом','investigate'},{'Наблюдать / ожидать','hold'},{'Вернуть автономность','auto'}}) do
   local op=v[2]; local b=panel:Button(v[1]); b.DoClick=function() if selected then RunConsoleCommand('xr_ai_observer',op,selected) end end
  end
  panel:Help('Выбери отряд, закрой Q, наведи прицел на землю и снова открой меню. Бой и лечение сохраняют приоритет. Динамические отряды могут разделяться.')
 end)
end)

hook.Add("PopulateToolMenu","XR_AI.EnvironmentMenu",function()
    spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_Environment","Окружение и тесты","","",function(panel)
        panel:ClearControls()
        panel:Help("Наведи прицел на NPC, закрой Q и используй xr_ai_environment_inspect. Метки памяти видны 15 секунд.")
        panel:Button("Запустить самопроверку", "xr_ai_test_environment")
        panel:Help("Отчёт: garrysmod/data/xr_ai/tests/. Тесты не создают NPC и не меняют приказы.")
    end)
end)

hook.Add("PopulateToolMenu","XR_AI.TestCenter",function()
 spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_TestCenter","Центр тестирования","","",function(panel)
  panel:ClearControls()
  panel:Help("Безопасные проверки: не создают NPC и не меняют игровые приказы. Только администратор.")
  for _,v in ipairs({{"Все проверки","all"},{"Быстрые модульные","quick"},{"Окружение","environment"},{"Навигация","navigation"},{"Регрессии","regression"},{"Тактическая оценка","tactical"},{"Сообщения о контакте","contact_reports"},{"Ядро агента","agent"}}) do
   panel:Button(v[1],"xr_ai_test",v[2])
  end
  panel:Help("Отчёт: garrysmod/data/xr_ai/tests/. Игровые проверки без NPC пропускаются.")
  panel:Help("Сценарии: режим наблюдателя, карта без NPC, один администратор, наведите прицел на пол; автоматический поиск ближайшей площадки. Объекты карты допустимы. Создаются временные NPC и объекты.")
  panel:Button("Запустить игровые сценарии", "xr_ai_test_scenarios")
  panel:Button("Сценарии + обычные тесты (один отчёт)", "xr_ai_test_scenarios", "full")
  panel:Button("Остановить сценарии", "xr_ai_test_scenarios", "stop")
  panel:Help('Сравнительный игровой тест: пустая карта, режиссёр, ровная площадка. 1v1 и 5v5 с обменом стартовых сторон.')
  panel:Button('Запустить сравнение фракций','xr_ai_test_combat')
  panel:Button('Остановить сравнение','xr_ai_test_combat','stop')
  panel:Help("Нагрузочные тесты: пустая карта, просторная ровная площадка, наблюдатель. 100 NPC могут вызвать лаги.")
  panel:Button("Нагрузка 10 / 25 / 50 / 100", "xr_ai_test_stress")
  for _,n in ipairs({10,25,50,100}) do panel:Button("Нагрузка: "..n.." NPC", "xr_ai_test_stress", tostring(n)) end
  panel:Button("Остановить нагрузку", "xr_ai_test_stress", "stop")
 end)
end)
