local settings, controls = {}, {}
local syncing=false
local function request()
    net.Start("XR_AI_SettingsRequest") net.SendToServer()
end
local function change(name,value)
    if syncing or not IsValid(LocalPlayer()) or not LocalPlayer():IsAdmin() then return end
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
local function section(panel,title,expanded)
    local form=vgui.Create("DForm",panel)
    form:SetName(title)
    panel:AddItem(form)
    form:SetExpanded(expanded and true or false)
    return form
end
local function admin(panel)
    if IsValid(LocalPlayer()) and LocalPlayer():IsAdmin() then return true end
    panel:Help("Только для администратора.")
    return false
end
local function choiceAction(panel,items,label,command,prefixArg)
    local selected=items[1][2]
    local combo=vgui.Create("DComboBox",panel)
    combo:SetSortItems(false)
    for _,item in ipairs(items) do combo:AddChoice(item[1],item[2]) end
    combo:ChooseOptionID(1)
    combo.OnSelect=function(_,_,_,value) selected=value end
    panel:AddItem(combo)
    local b=panel:Button(label)
    b.DoClick=function() if prefixArg then RunConsoleCommand(command,prefixArg,selected) else RunConsoleCommand(command,selected) end end
end
hook.Add("AddToolMenuCategories","XR_AI.Category",function()
    spawnmenu.AddToolCategory("Utilities","XR_AI","XR Advanced AI")
end)
hook.Add("PopulateToolMenu","XR_AI.Menu",function()
    spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_Main","Настройки","","",function(panel)
        panel:ClearControls()
        panel:Help("XR Advanced AI — симулятор NPC")
        if admin(panel) then
            checkbox(panel,"Включить XR AI","xr_ai_enabled")
            panel:Help("Сложность восприятия и памяти")
            local combo=vgui.Create("DComboBox",panel)
            combo:SetSortItems(false)
            for i,label in ipairs({"Лёгкая","Обычная","Сложная","Экспертная","Максимальная","Пользовательская"}) do combo:AddChoice(label,i) end
            combo:ChooseOptionID(settings.xr_ai_difficulty or 2)
            combo.OnSelect=function(_,_,_,v) change("xr_ai_difficulty",v) end
            panel:AddItem(combo) controls.xr_ai_difficulty=combo
            checkbox(panel,"Случайные специализации NPC","xr_ai_random_specialization")
            local advanced=section(panel,"Расширенные настройки сервера",false)
            for _,item in ipairs({{"Инспектор NPC","debug"},{"Журнал событий","log"},{"Управление NPC","control"},{"Группы и отряды","groups"},{"Социальный интеллект","social"},{"Задачи отрядов","squad_tasks"},{"Устойчивые задачи NPC","persistent_tasks"},{"Тактическая оценка","tactical"},{"Боевой интеллект (эксперимент)","combat"},{"Сообщения о контакте","contact_reports"},{"Ядро агента","agent"},{"Адаптация исследования","agent_learning"},{"Самостоятельное изучение карты","exploration"}}) do
                checkbox(advanced,item[1],"xr_ai_"..item[2])
            end
            advanced:Help("Построение MOVE: 0 — прежнее, 1 — линия, 2 — сетка")
            slider(advanced,"Построение перемещения","xr_ai_move_layout",0,2)
            advanced:Help("Ручные параметры включают пользовательский профиль")
            for _,item in ipairs({{"Зрение, %","sight"},{"Память, %","memory"},{"Частота анализа, %","reaction"},{"Слух, %","hearing"}}) do slider(advanced,item[1],"xr_ai_custom_"..item[2],50,175) end
            for _,item in ipairs({{"Альянс, %","combine"},{"Метрокопы, %","metropolice"},{"Повстанцы, %","rebel"}}) do slider(advanced,item[1],"xr_ai_scale_"..item[2],50,150) end
            advanced:Button("Обновить настройки").DoClick=request
            local reset=advanced:Button("Восстановить настройки")
            reset.DoClick=function() Derma_Query("Сбросить параметры XR AI?","XR Advanced AI","Да",function() change("reset",0) end,"Отмена") end
            request()
        end
        local hud=section(panel,"Интерфейс и HUD",false)
        hud:NumSlider("Режим инспектора (0–2)","xr_ai_inspector_mode",0,2,0)
        hud:CheckBox("Компактные мысли NPC","xr_ai_agent_hud")
        hud:NumSlider("Размер мыслей","xr_ai_agent_hud_size",10,20,0)
        hud:CheckBox("Метки лечения NPC","xr_ai_medical_markers")
        hud:CheckBox("HUD приказов","xr_ai_orders_hud")
        hud:NumSlider("Масштаб HUD приказов","xr_ai_orders_scale",0.8,3,1)
        hud:CheckBox("Метки точек интереса","xr_ai_poi_markers")
        hud:CheckBox("Метки песочницы и счёт","xr_ai_sandbox_markers")
    end)
    spawnmenu.AddToolMenuOption("Utilities","XR_AI","XR_AI_Builder","NPC и отряды","","",function(panel)
        panel:ClearControls()
        if not admin(panel) then return end
        panel:Help("Создание NPC и настройка отрядов. Наведи прицел перед открытием Q.")
        panel:Button("Открыть конструктор").DoClick=function() XR_AI.OpenBuilder() end
        local edit=section(panel,"Настройка NPC под прицелом",false)
        local specs={{"По умолчанию","auto"},{"Случайная","random"}}
        for _,v in ipairs(XR_AI.Specializations) do specs[#specs+1]={v.name,v.id} end
        edit:Help("Специализация")
        choiceAction(edit,specs,"Назначить специализацию","xr_ai_specialization")
        edit:Help("Предпочтительная командная роль")
        choiceAction(edit,{{"Автоматически","auto"},{"Командир","commander"},{"Заместитель","deputy"}},"Назначить роль","xr_ai_command_role")
        local fixed=section(panel,"Постоянные отряды",false)
        fixed:Help("Закрепи группу или выбери существующий отряд. Затем можно присоединить или исключить NPC под прицелом.")
        choiceAction(fixed,{{"Закрепить группу","lock"},{"Выбрать отряд","select"},{"Присоединить NPC","join"},{"Исключить NPC","leave"}},"Выполнить","xr_ai_squad_membership")
    end)
end)
local playerSquadInfo={}
local playerSquadRevision=0
net.Receive('XR_AI_PlayerSquadInfo',function() playerSquadInfo=net.ReadTable(); playerSquadRevision=playerSquadRevision+1 end)
hook.Add('PopulateToolMenu','XR_AI.PlayerSquadMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_PlayerSquad','Игрок и отряд','','',function(panel)
    panel:ClearControls()
    local names={default="Стандартные отношения",combine="Альянс",rebel="Сопротивление",observer="Нейтральная сторона"}
    local faction=vgui.Create('DLabel',panel); faction:SetDark(true); faction:SetTall(24); panel:AddItem(faction)
    faction.Think=function(self) if IsValid(LocalPlayer()) then self:SetText("Сторона: "..(names[LocalPlayer():GetNW2String("XR_AI_Faction","default")] or "?")) end end
    choiceAction(panel,{{names.default,"default"},{names.combine,"combine"},{names.rebel,"rebel"},{names.observer,"observer"}},"Выбрать сторону","xr_ai_player_faction")
    local squad=section(panel,"Мой отряд",false)
        squad:Help('Выбери фракцию, подойди к союзному NPC постоянного отряда и наведи прицел. Динамическую группу сначала закрепи в NPC и отряды.')
        squad:Button('Вступить в отряд NPC','xr_ai_player_squad','join')
        squad:Button('Покинуть отряд','xr_ai_player_squad','leave')
        local status=vgui.Create('DLabel',squad)
        status:SetDark(true); status:SetWrap(true); status:SetAutoStretchVertical(true)
        status:SetText('Вне отряда'); squad:AddItem(status)
        local list=vgui.Create('DListView',squad)
        list:SetTall(240); list:SetMultiSelect(false)
        list:AddColumn('NPC'):SetFixedWidth(40); list:AddColumn('Роль'):SetFixedWidth(65); list:AddColumn('Спец.')
        squad:AddItem(list)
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
    local command=section(panel,"Командование отрядом",false)
  local status=vgui.Create('DLabel',command); status:SetDark(true); status:SetTall(24); command:AddItem(status)
  status.Think=function(self) if IsValid(LocalPlayer()) then self:SetText(LocalPlayer():GetNW2Bool('XR_AI_PlayerCommander',false) and 'Ты командуешь отрядом' or 'Ты не командир') end end
    choiceAction(command,{{"Принять командование","claim"},{"Передать командование NPC","release"},{"Автономные решения","auto"},{"Собраться возле меня","regroup"},{"Ожидать","hold"},{"Исследовать точку под прицелом","investigate"}},"Выполнить команду","xr_ai_player_command")
    local orders=section(panel,"Полученные приказы",true)
    XR_AI.BuildPlayerOrdersPanel(orders)
 end)
end)

-- RTS still uses the server-supplied observer list; the duplicate Q command list is gone.
net.Receive('XR_AI_ObserverList',function() XR_AI.ObserverRows=net.ReadTable() end)
hook.Add('PopulateToolMenu','XR_AI.ObserverMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_Observer','Наблюдатель / RTS','','',function(panel)
    panel:ClearControls()
    panel:Help('Свободный полёт. Выйти — вернуться к исходной позиции.')
    local toggle=panel:Button('Войти в режим наблюдателя')
    toggle.Think=function(self)
        local p=LocalPlayer(); if IsValid(p) then self:SetText(p:GetNW2Bool('XR_AI_ObserverActive',false) and 'Выйти из режима наблюдателя' or 'Войти в режим наблюдателя') end
    end
    toggle.DoClick=function() local p=LocalPlayer(); if IsValid(p) then RunConsoleCommand('xr_ai_observer',p:GetNW2Bool('XR_AI_ObserverActive',false) and 'exit' or 'enter') end end
    if IsValid(LocalPlayer()) and LocalPlayer():IsAdmin() then
        choiceAction(panel,{{'Режиссёр','director'},{'Пассивный наблюдатель','spectator'}},'Применить режим','xr_ai_observer','mode')
        panel:Help('Командование отрядами — в RTS. Закрой Q, затем нажми F9. Если клавиша не назначена: bind F9 xr_ai_rts')
    end
 end)
end)
