-- Server-independent, bounded knowledge of sandbox observations. No engine queries.
local M={TTL={cells=90,points=120,visits=90},Limit={cells=256,points=32,visits=128}}
function M.Side(profile)
    if profile=='Combine' or profile=='Metropolice' then return 'Combine' end
    if profile=='Rebel' then return 'Resistance' end
end
function M.New()
    return {Combine={cells={},points={},visits={}},Resistance={cells={},points={},visits={}}}
end
function M.Fresh(kind,r,now)
    return r and r.time<=now and now-r.time<M.TTL[kind] or false
end
function M.Confidence(kind,r,now)
    return M.Fresh(kind,r,now) and math.max(0,1-(now-r.time)/M.TTL[kind]) or 0
end
function M.Prune(db,now)
    for _,side in pairs(db) do
        for kind,rows in pairs(side) do
            for key,r in pairs(rows) do if not M.Fresh(kind,r,now) then rows[key]=nil end end
        end
    end
end
-- A new report must carry its original observation time; relaying never renews it.
function M.Put(db,side,kind,key,r,now)
    local rows=db[side] and db[side][kind]
    if not rows or key==nil or not M.Fresh(kind,r,now) then return false end
    local old=rows[key]
    if old and old.time>=r.time then return false end
    local p=r.pos
    if not p then return false end
    rows[key]={time=r.time,pos={x=p.x,y=p.y,z=p.z},source=r.source,classification=r.classification,owner=r.owner,name=r.name,kind=r.kind}
    -- Replacing an existing record cannot increase the size.
    if old then return true,not M.Fresh(kind,old,now) or (kind=='points' and old.owner~=r.owner) end
    local count,oldest,oldKey=0,math.huge,nil
    for k,v in pairs(rows) do
        count=count+1
        if v.time<oldest or (v.time==oldest and (oldKey==nil or tostring(k)<tostring(oldKey))) then oldest,oldKey=v.time,k end
    end
    if count>M.Limit[kind] then rows[oldKey]=nil end
    return rows[key]~=nil,not M.Fresh(kind,old,now) or (kind=='points' and old.owner~=r.owner)
end
function M.Get(db,side,kind,key,now)
    local r=db[side] and db[side][kind] and db[side][kind][key]
    if M.Fresh(kind,r,now) then return r end
end
function M.ClearPoints(db)
    for _,side in pairs(db) do side.points={} end
end
function M.Summary(db,now)
    local out={}
    for side,kinds in pairs(db) do
        local s={cells=0,points=0,visits=0,classes={},knownPoints={}}
        for kind,rows in pairs(kinds) do
            for k,r in pairs(rows) do
                if M.Fresh(kind,r,now) then
                    s[kind]=s[kind]+1
                    if kind=='cells' then local c=r.classification or 'unknown'; s.classes[c]=(s.classes[c] or 0)+1 end
                    if kind=='points' then s.knownPoints[#s.knownPoints+1]={id=k,kind=r.kind,name=r.name,owner=r.owner,age=now-r.time,confidence=M.Confidence(kind,r,now)} end
                end
            end
        end
        table.sort(s.knownPoints,function(a,b) return a.id<b.id end)
        out[side]=s
    end
    return out
end
return M
