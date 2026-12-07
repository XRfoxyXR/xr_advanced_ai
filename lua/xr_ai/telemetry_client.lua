local status, pathLabel, summaryButton
local report=''
local function send(cmd,interval)
    net.Start('XR_AI_TelemetryCommand'); net.WriteUInt(cmd,2)
    if cmd==1 then net.WriteUInt(interval or 1,2) end
    net.SendToServer()
end
net.Receive('XR_AI_TelemetryState',function()
    local active=net.ReadBool(); local path=net.ReadString(); local summary=net.ReadString()
    report='garrysmod/data/'..path..'\n'..summary
    if IsValid(status) then status:SetText(active and 'Запись активна' or 'Запись остановлена') end
    if IsValid(pathLabel) then pathLabel:SetText(path~='' and ('data/'..path) or 'Файл ещё не создан'); pathLabel:SizeToContentsY() end
    if IsValid(summaryButton) then summaryButton:SetEnabled(not active and summary~='') end
end)
hook.Add('PopulateToolMenu','XR_AI.TelemetryMenu',function()
    spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_Telemetry','Запись и диагностика','','',function(panel)
        panel:ClearControls()
        if not LocalPlayer():IsAdmin() then panel:Help('Только для администратора.'); return end
        panel:Help('Запись событий и состояния NPC в один текстовый файл JSONL. Лимит: около 32 МБ или 30 минут. Сводка controlAudit отдельно учитывает решения, снимки и результаты перемещения.')
        status=panel:Help('Получение статуса...')
        local interval=1
        local combo=vgui.Create('DComboBox',panel)
        for i,v in ipairs({'0,5 с','1 с','2 с','5 с'}) do combo:AddChoice(v,i-1) end
        combo:ChooseOptionID(2); combo.OnSelect=function(_,_,_,v) interval=v end; panel:AddItem(combo)
        panel:Button('Начать запись').DoClick=function() send(1,interval) end
        panel:Button('Остановить запись').DoClick=function() send(2) end
        panel:Button('Обновить статус').DoClick=function() send(0) end
        pathLabel=panel:Help('Файл ещё не создан')
        summaryButton=panel:Button('Копировать путь и сводку'); summaryButton:SetEnabled(false)
        summaryButton.DoClick=function() SetClipboardText(report) end
        send(0)
    end)
end)
