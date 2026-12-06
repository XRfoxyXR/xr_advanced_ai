local mode=CreateClientConVar('xr_ai_agent_hud','1',true,false,'Compact agent labels',0,1)
local size=CreateClientConVar('xr_ai_agent_hud_size','14',true,false,'Label font size',10,20)
local rows,last={},0
local goals={ENGINE='Штатное действие',EXPLORE_AREA='Изучение карты',SEARCH_MEMORY='Поиск',CHECK_EVENT='Проверка события',FOLLOW_ORDER='Приказ',HELP_ALLY='Помощь',RECOVER='Отдых'}
local reasons={GAME_OBJECTIVE='Игровая точка',EXPLORE='Изучаю окружение',IDLE='Ожидание',CONTACT='Контакт',ALLY_CONTACT='Сообщение',SQUAD_SOUND='Сведения отряда',SQUAD='Задача отряда',MEDICAL='Лечение',FATIGUE='Усталость',MEMORY='Воспоминание',SOUND='Звук',CAUTION='Осторожность'}
local phases={SELECTED='выбор',EXECUTE='выполнение',COMPLETE='готово',REVIEW='пересмотр',OBSERVE_AREA='осмотр',DELEGATED='движок',OBSERVE='наблюдение'}
local function font() surface.CreateFont('XR_AI_AgentSmall',{font='Tahoma',size=size:GetInt(),weight=500,extended=true}) end
font(); cvars.AddChangeCallback('xr_ai_agent_hud_size',font,'XR_AI.AgentHUDSize')
net.Receive('XR_AI_AgentHUD',function() rows=net.ReadTable(); last=RealTime() end)
local function send()
    local p=LocalPlayer(); if not IsValid(p) or not p:IsAdmin() then return end
    net.Start('XR_AI_AgentHUD'); net.WriteBool(mode:GetBool()); net.SendToServer()
end
timer.Create('XR_AI.AgentHUDRequest',2,0,send)
hook.Add('HUDPaint','XR_AI.AgentLabels',function()
    if not mode:GetBool() or RealTime()-last>1.3 or not IsValid(LocalPlayer()) or not LocalPlayer():IsAdmin() then return end
    local occupied={}; surface.SetFont('XR_AI_AgentSmall')
    for _,v in ipairs(rows) do
        if IsValid(v.entity) then
            local pos=v.entity:GetPos()+Vector(0,0,v.entity:OBBMaxs().z+12)
            local s=pos:ToScreen()
            if s.visible and s.x>0 and s.x<ScrW() and s.y>0 and s.y<ScrH() then
                local a=reasons[v.reason] or v.reason or '—'; local b=(goals[v.goal] or v.goal or '—')..' · '..(phases[v.phase] or '—')
                if v.recentExplore then b='Участок изучен' elseif v.action=='REGROUP' and v.layout then a='Перемещение отряда'; b=(v.layout==1 and 'Линия' or 'Сетка')..' · '..(phases[v.phase] or '—') elseif v.phase=='DELEGATED' then b='Управление: Source' elseif v.goal=='EXPLORE_AREA' then b=v.phase=='OBSERVE_AREA' and 'Осмотр участка' or v.phase=='REVIEW' and 'Пересмотр задачи' or v.phase=='COMPLETE' and 'Участок изучен' or 'Перемещение к участку' end
                if v.experimental then
                    local states={IDLE='Выбор задачи',TRAVEL='Перемещение',OBSERVE='Осмотр участка',DONE='Задача выполнена',FAILED='Пересмотр задачи',CANCELLED='Задача отменена',HOLD='Ожидаю приказа',NO_NAV='Нет navmesh',NO_TARGET='Нет видимой цели',PAUSED='Пауза'}
                    a='XR Agent · '..(v.mode=='AUTO' and 'автономно' or 'приказ'); b=states[v.phase] or 'Выбор задачи'
                end
                local wa,h=surface.GetTextSize(a); local wb=surface.GetTextSize(b); local w=math.max(wa,wb)+10; local height=h*2+5; local x=s.x-w/2; local y=s.y-height
                local overlap=x<0 or x+w>ScrW() or y<0
                for _,r in ipairs(occupied) do if x<r.x+r.w and x+w>r.x and y<r.y+r.h and y+height>r.y then overlap=true; break end end
                if not overlap then
                    occupied[#occupied+1]={x=x,y=y,w=w,h=height}
                    draw.RoundedBox(3,x,y,w,height,Color(15,20,27,165))
                    draw.SimpleText(a,'XR_AI_AgentSmall',s.x,y+2,Color(230,220,170),TEXT_ALIGN_CENTER)
                    draw.SimpleText(b,'XR_AI_AgentSmall',s.x,y+h+2,Color(205,230,218),TEXT_ALIGN_CENTER)
                end
            end
        end
    end
end)
