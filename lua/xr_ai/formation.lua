-- Cosmetic/group travel layout for explicit sandbox MOVE orders, not combat AI.
local F={}; XR_AI.Formation=F
function F.Offset(mode,index,count,dx,dy)
    local length=math.sqrt(dx*dx+dy*dy)
    if length<1 then dx,dy=1,0 else dx,dy=dx/length,dy/length end
    local forward,side=0,0
    if mode==1 then -- line
        side=(index-(count+1)/2)*96
    elseif mode==2 then -- compact rectangular grid
        local cols=math.ceil(math.sqrt(count)); local rows=math.ceil(count/cols)
        local row=math.floor((index-1)/cols); local col=(index-1)%cols
        local width=math.min(cols,count-row*cols)
        forward=((rows-1)/2-row)*96; side=(col-(width-1)/2)*96
    else return nil end
    return forward*dx-side*dy,forward*dy+side*dx
end
-- Freeze the layout for a particular order, so slots do not rotate on every update.
function F.Layout(previous,issued,mode,ids,dx,dy)
    local key=table.concat(ids,':')
    if previous and previous.issued==issued and previous.mode==mode and previous.key==key then return previous end
    local out={issued=issued,mode=mode,key=key,slots={}}
    for i,id in ipairs(ids) do local x,y=F.Offset(mode,i,#ids,dx,dy); if x then out.slots[id]={x=x,y=y} end end
    return out
end
