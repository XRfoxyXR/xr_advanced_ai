local order={}
local names={INVESTIGATE='Исследовать точку',WAIT='Ожидать указаний',REGROUP='Вернуться к командиру',WATCH='Наблюдать за обстановкой',COMBAT='Поддержать отряд в бою',RECOVERY='Восстановиться'}
local statuses={pending='Ожидает ответа',accepted='Принят',declined='Отклонён',completed='Выполнен',reported='Доклад отправлен',expired='Истёк'}
local function text() return (names[order.kind] or 'Нет приказа')..' | '..(statuses[order.status] or '') end
local function respond(action) if order.id then RunConsoleCommand('xr_ai_player_order',action,tostring(order.id)) end end
net.Receive('XR_AI_PlayerOrder',function()
 local new=net.ReadTable()
 if new.id and new.id~=order.id then chat.AddText(Color(100,200,150),'[XR AI] ',color_white,names[new.kind] or new.kind) end
 order=new
end)
local enabled=CreateClientConVar('xr_ai_orders_hud','1',true,false)
hook.Add('HUDPaint','XR_AI.PlayerOrdersHUD',function()
 if not enabled:GetBool() or not order.id or not IsValid(LocalPlayer()) then return end
 local x,y=24,ScrH()*0.32
 draw.SimpleTextOutlined('XR AI | '..order.group..' | #'..order.leader,'DermaDefaultBold',x,y,Color(100,220,160),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP,1,color_black)
 draw.SimpleTextOutlined(text(),'DermaDefaultBold',x,y+20,color_white,TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP,1,color_black)
 if order.status=='pending' or order.status=='accepted' then
  draw.SimpleTextOutlined('Q → Приказы | '..order.remaining..' с','DermaDefault',x,y+40,color_white,TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP,1,color_black)
  if order.target then
   local v=Vector(order.target.x,order.target.y,order.target.z); local pos=(v+Vector(0,0,48)):ToScreen()
   if pos.visible and pos.x>=0 and pos.x<=ScrW() and pos.y>=0 and pos.y<=ScrH() then
    draw.SimpleTextOutlined((order.kind=='REGROUP' and 'Сбор: ' or 'Цель: ')..math.floor(LocalPlayer():GetPos():Distance(v))..' units','DermaDefaultBold',pos.x,pos.y,Color(100,220,160),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER,1,color_black)
   end
  end
 end
end)
hook.Add('PopulateToolMenu','XR_AI.PlayerOrdersMenu',function()
 spawnmenu.AddToolMenuOption('Utilities','XR_AI','XR_AI_PlayerOrders','Приказы','','',function(panel)
  panel:ClearControls(); panel:CheckBox('Показывать HUD приказов','xr_ai_orders_hud')
  local status=vgui.Create('DLabel',panel); status:SetDark(true); status:SetWrap(true); status:SetAutoStretchVertical(true); status:SetText('Нет приказа'); panel:AddItem(status)
  local a=panel:Button('Принять'); a.DoClick=function() respond('accept') end
  local b=panel:Button('Отклонить / отказаться'); b.DoClick=function() respond('decline') end
  local c=panel:Button('Доложить о выполнении'); c.DoClick=function() respond('report') end
  status.Think=function(self)
   self:SetText(order.id and (order.group..' | Командир #'..order.leader..'\n'..text()) or 'Нет приказа')
   a:SetEnabled(order.status=='pending'); b:SetEnabled(order.status=='pending' or order.status=='accepted'); c:SetEnabled(order.status=='accepted' and order.kind~='REGROUP')
  end
  panel:Help('Сбор проверяется сервером. Остальные задачи допускают ручной доклад, не автоматическую проверку. Управление игроком не перехватывается.')
 end)
end)
