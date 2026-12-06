local snapshot,expires
local names={open_sample="Открытая проба",boundary="Граница",incline="Наклон",steep="Крутой склон",blocked="Занято"}
net.Receive('XR_AI_EnvironmentView',function()
    snapshot=net.ReadTable(); expires=RealTime()+15
end)
hook.Add('HUDPaint','XR_AI.EnvironmentView',function()
    if not snapshot or RealTime()>expires or not IsValid(LocalPlayer()) or not LocalPlayer():IsAdmin() then return end
    draw.SimpleText('XR AI | '..snapshot.id..' | память окружения','DermaDefaultBold',20,ScrH()*0.32,Color(110,240,185))
    draw.SimpleText('Свои: '..snapshot.localCount..' / отряд: '..snapshot.sharedCount,'DermaDefault',20,ScrH()*0.32+18,color_white)
    for _,r in ipairs(snapshot.points or {}) do
        local p=(r.pos+Vector(0,0,12)):ToScreen()
        if p.visible and p.x>=0 and p.x<=ScrW() and p.y>=0 and p.y<=ScrH() then
            local c=not r.walkable and Color(240,110,110) or r.source=='shared' and Color(110,170,255) or Color(100,235,150)
            draw.RoundedBox(3,p.x-4,p.y-4,8,8,c)
            draw.SimpleText(string.format('%s | %.2f | %.0fс',names[r.kind] or '?',r.quality or r.score,r.age),'DermaDefault',p.x+7,p.y,c)
        end
    end
end)
