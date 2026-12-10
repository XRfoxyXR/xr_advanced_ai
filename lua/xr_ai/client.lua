local data, updated = {}, 0
local mode=CreateClientConVar("xr_ai_inspector_mode","2",true,false,"0 off, 1 compact, 2 detailed",0,2)
net.Receive("XR_AI_Inspect",function() data=net.ReadTable(); updated=RealTime() end)
surface.CreateFont("XR_AI_Title",{font="Tahoma",size=24,weight=700,extended=true})
surface.CreateFont("XR_AI_Text",{font="Tahoma",size=19,weight=500,extended=true})
local classNames={combine_soldier="Солдат Альянса",combine_elite="Элитный солдат",combine_prison_guard="Охранник Нова Проспект",metropolice="Метрокоп",rebel="Повстанец",rebel_medic="Медик Сопротивления"}
local states={IDLE="Ожидание",CONTACT="Контакт (с учётом задержки)",REMEMBERED="Помню противника",HEARD="Слышу звук"}
local actions={COVER="Укрытие",RELOAD="Перезарядка",ENGAGE="Атака",APPROACH="Сближение",REPOSITION="Смена позиции",EXPLORE="Изучение карты",REGROUP="Сбор отряда",HEAL="Лечение",REST="Отдых (Source)",NATIVE="Штатный ИИ",SEARCH="Поиск",INVESTIGATE="Исследование звука"}
local executions={COMBAT_REQUESTED="Запрос боя",COMBAT_RUNNING="Боевое действие",EXPLORATION_OBSERVE="Осмотр участка",MEDICAL_APPROACH="Иду к пациенту",MEDICAL_TREATING="Лечение",MEDICAL_DONE="Лечение завершено",PAUSED="Пауза",REST_NATIVE="Штатный режим отдыха",NO_GROUND="Нет точки на земле",ARRIVED="Цель достигнута",TIMEOUT="Время истекло",INTERRUPTED="Прервано",OFF="Наблюдение",NATIVE="Source",ENGINE="Приоритет Source",RUNNING="Выполняется",FINISHED="Завершено / прервано",COOLDOWN="Пауза",NO_PATH="Нет точки на земле",NEAR="Уже рядом",ISSUED="Команда отправлена"}
local kinds={weapon="Оружие",step="Шаги",explosion="Взрыв"}
hook.Add("HUDPaint","XR_AI.Inspector",function()
    if mode:GetInt()==0 then return end
    if not data.id or RealTime()-updated>1 then return end
    local w=math.min(480,ScrW()-32)
    local x,y=ScrW()-w-16,math.floor(ScrH()*0.22)
    local lines={states[data.state] or data.state, string.format("Здоровье: %d / %d",data.hp,data.maxhp),"Видимых противников: "..data.visible,"В памяти: "..data.memory, "Последний контакт: "..(data.age and string.format("%.1f с",data.age) or "—"),"Звук: "..(kinds[data.heard] or "—"),string.format("Смелость: %.2f   Агрессия: %.2f",data.courage,data.aggression),string.format("Дисциплина: %.2f   Выживание: %.2f",data.discipline,data.survival)}
    if data.skills then
        table.insert(lines,1,"Класс: "..(classNames[data.classID] or data.classID))
        table.insert(lines,2,string.format("Подготовка: %.0f%%  Память: %.1f с",data.skills.training*100,data.skills.memoryDuration))
    end
    if data.curiosity then lines[#lines+1]=string.format("Любопытство: %.2f",data.curiosity) end
    if data.action then
        lines[#lines+1]="Решение: "..(actions[data.action] or data.action).." ("..tostring(data.score)..")"
        lines[#lines+1]="Управление: "..(data.control and "ВКЛ" or "ВЫКЛ")
        lines[#lines+1]="Исполнение: "..(executions[data.execution] or "—")
        if data.distance then lines[#lines+1]=string.format("До цели: %.0f units",data.distance) end
        lines[#lines+1]="Schedule: "..tostring(data.schedule or "—")
    end
    if data.combat and mode:GetInt()==2 then
        local b=data.combat
        if b.result then lines[#lines+1]="Бой: "..b.result end
        if b.plan then lines[#lines+1]="Боевой план: "..table.concat(b.plan.steps or {}," → ") end
        if b.space and b.space.known then lines[#lines+1]=string.format("Локальная проходимость: %.0f%% (%d наблюд.)",b.space.quality*100,b.space.count) end
    end
    local m=data.motivation
    if m then
        lines[#lines+1]="--- Внутреннее состояние ---"
        lines[#lines+1]=string.format("Страх: %.2f   Стресс: %.2f",m.fear,m.stress)
        lines[#lines+1]=string.format("Уверенность: %.2f   Мораль: %.2f",m.confidence,m.morale)
        lines[#lines+1]=string.format("Бдительность: %.2f   Усталость: %.2f",m.alertness,m.fatigue)
        lines[#lines+1]=string.format("Опасность: %.2f   Осторожность: %.2f",m.danger,m.safety)
        lines[#lines+1]=string.format("Отдых: %.2f   Интерес: %.2f",m.restNeed or 0,m.interest or 0)
        lines[#lines+1]="Восстановление: "..(m.recovery and "Да" or "Нет")
    end
    if data.lastOutcome then lines[#lines+1]="Последний итог: "..(executions[data.lastOutcome] or data.lastOutcome) end
    local g=data.group
    if g then
        lines[#lines+1]="--- Группа "..g.id.." ---"
        lines[#lines+1]="Фракция: "..(g.faction or "—")
        lines[#lines+1]=string.format("Участники: %d   Среднее HP: %.0f%%",g.count,g.health*100)
        lines[#lines+1]=string.format("Средняя усталость: %.2f",g.fatigue)
        lines[#lines+1]=string.format("Общие звуковые события: %d",g.sounds)
    end
    local social=data.social
    if social then
        lines[#lines+1]="--- Социальное состояние ---"
        lines[#lines+1]=string.format("Поддержка: %.2f   Потери: %.2f",social.support,social.loss)
        lines[#lines+1]=string.format("Тревога: %.2f   Стресс группы: %.2f",social.alert,social.peerStress)
        lines[#lines+1]=string.format("Сообщения: %d   Союзники рядом: %d",social.reports,social.peers)
    end
    if mode:GetInt()==1 then
        lines={"Класс: "..(classNames[data.classID] or "—"),states[data.state] or data.state,string.format("HP: %d / %d",data.hp,data.maxhp),"Решение: "..(actions[data.action] or "—"),"Исполнение: "..(executions[data.execution] or "—"),g and ("Группа: "..g.id.." / "..g.count) or "Без группы"}
    end
    if data.tactical then
        local t=data.tactical
        local labels={QUIET="Спокойствие",TASK="Задача",ALERT="Тревога",ENGAGED="Контакт",STRAINED="Напряжение",RECOVERY="Восстановление"}
        table.insert(lines,2,"Обстановка: "..(labels[t.state] or t.state))
        if mode:GetInt()==2 then lines[#lines+1]=string.format("Нагрузка: %.0f%% | Готовность: %.0f%%",t.pressure*100,t.readiness*100) end
    end
    if data.fixedSquad then lines[#lines+1]="Постоянный отряд: "..data.fixedSquad end
    if g and g.mode=="fixed" then lines[#lines+1]="Вдали от командира: "..(g.separatedCount or 0) end
    local spec=XR_AI.SpecializationByID[data.specialization or ""]
    table.insert(lines,2,"Специализация: "..(spec and spec.name or "—"))
    if data.leadership then
        local l=data.leadership
        local roles={commander="Командир",deputy="Заместитель",member="Боец",independent="Вне отряда"}
        table.insert(lines,3,"Роль: "..(roles[l.role] or l.role))
        if mode:GetInt()==2 then
            lines[#lines+1]=string.format("Лидерство: %.0f%% | Командир: %s",l.score*100,l.commander and ("#"..l.commander) or "—")
            lines[#lines+1]="Заместитель: "..(l.deputy and ("#"..l.deputy) or "—")
        end
    end
    if g and g.task then
        local states={IDLE="Ожидание",REGROUP="Сбор",INVESTIGATE="Исследование",ALERT="Тревога",COMBAT="Контакт",RECOVERY="Восстановление"}
        local duties={WAIT="Ожидание",WATCH="Наблюдение",INVESTIGATE="Исследование",REGROUP="Сбор",RALLY_ANCHOR="Точка сбора",RECOVER="Восстановление",MEDICAL_SUPPORT="Медпомощь",NATIVE_COMBAT="Штатный бой"}
        lines[#lines+1]="Задача отряда: "..(states[g.task.state] or g.task.state)
        if data.squadOrder then lines[#lines+1]="Обязанность: "..(duties[data.squadOrder.duty] or data.squadOrder.duty) end
    end
    if data.persistentTask then
        local t=data.persistentTask
        local labels={ASSIGNED="назначена",ACCEPTED="принята",RUNNING="выполняется",SUSPENDED="приостановлена",RETRY_WAIT="ожидание повтора",COMPLETED="выполнена",FAILED="не выполнена",CANCELLED="отменена"}
        lines[#lines+1]="Задание #"..t.id..": "..(labels[t.status] or t.status)
        if mode:GetInt()==2 then lines[#lines+1]=string.format("Попытки: %d | Сбои: %d / 3",t.attempts,t.failures) end
    end
    if data.medical then
        if data.medical.mode=="native" then lines[#lines+1]="Лечение: штатный Source"
        else lines[#lines+1]=string.format("Аптечки: %d / %d | HP +%d",data.medical.charges,data.medical.capacity,data.medical.healed) end
    end
    if data.agent and data.agent.plan then
        local a=data.agent.plan
        lines[#lines+1]='Цель: '..a.goal..' | '..a.phase
        if mode:GetInt()==2 then
            lines[#lines+1]='План #'..a.revision..' | '..a.reason
            local e=data.agent.exploration; if e then lines[#lines+1]=string.format('Изучение: %s | +%d / −%d',e.phase,e.completed,e.failed) end
            for _,k in ipairs({'SEARCH','INVESTIGATE','EXPLORE'}) do local e=data.agent.experience[k]; if e then lines[#lines+1]=string.format('Опыт %s: %d / %+.2f',k,e.count,e.value) end end
        end
    end
    if data.paused then table.insert(lines,1,"Симуляция на паузе") end
    local step=math.min(25,math.max(12,math.floor((ScrH()-58)/#lines)))
    local height=42+#lines*step
    y=math.max(8,math.min(y,ScrH()-height-8))
    draw.RoundedBox(8,x,y,w,height,Color(17,23,30,235))
    draw.SimpleText(data.id,"XR_AI_Title",x+12,y+8,Color(130,220,170))
    for i,line in ipairs(lines) do draw.SimpleText(line,"XR_AI_Text",x+12,y+36+(i-1)*step,color_white) end
end)
