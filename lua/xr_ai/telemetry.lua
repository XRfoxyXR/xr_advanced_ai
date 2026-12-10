-- Server-side diagnostic recording; no changes to decision policy.
local S, lastPath, lastSummary
local serial=0
local ids=setmetatable({}, {__mode='k'})
local function uid(npc)
    if not ids[npc] then serial=serial+1; ids[npc]=serial end
    return ids[npc]
end
local function actor(ent)
    if not IsValid(ent) then return 'world/unknown' end
    if ent:IsPlayer() then return 'player' end
    if ent:IsNPC() then return {id=uid(ent),class=ent:GetClass()} end
    return ent:GetClass()
end
local function write(kind, payload)
    if not S then return end
    local line=util.TableToJSON({t=math.Round(SysTime()-S.start,3),type=kind,data=payload},false)
    if not line then S.skipped=S.skipped+1; return end
    S.counts[kind]=(S.counts[kind] or 0)+1
    S.buffer[#S.buffer+1]=line..'\n'
    S.bytes=S.bytes+#line+1
    if #S.buffer>=100 then file.Append(S.path,table.concat(S.buffer)); S.buffer={} end
end
local function flush()
    if S and #S.buffer>0 then file.Append(S.path,table.concat(S.buffer)); S.buffer={} end
end
local function settings()
    local out={}
    for _,key in ipairs({'faction_knowledge','persistent_tasks','move_layout','random_specialization','agent','agent_learning','exploration','observer_director','contact_reports','tactical','combat','position_reservation','spatial_selection','environment','enabled','debug','log','control','groups','squad_tasks','social','difficulty','custom_sight','custom_memory','custom_reaction','custom_hearing','scale_combine','scale_metropolice','scale_rebel'}) do
        local cv=GetConVar('xr_ai_'..key); if cv then out[key]=cv:GetString() end
    end
    return out
end
local function snap(npc,data)
    local v=XR_AI.Snapshot(npc,data)
    v.uid=uid(npc); v.events=nil
    v.controlAudit=XR_AI.ControlAudit.Snapshot(npc,data)
    local p=npc:GetPos(); v.position={x=p.x,y=p.y,z=p.z}
    return v
end
function XR_AI.TelemetrySpawn(npc,data)
    if S then write('spawn',snap(npc,data)) end
end
function XR_AI.TelemetryEvent(data,message)
    if S then write('ai_event',{id=data.id,message=message}) end
end
function XR_AI.TelemetryDecision(npc,data,elapsed)
    if not S then return end
    S.decisions=S.decisions+1; S.cpu=S.cpu+elapsed; S.peak=math.max(S.peak,elapsed)
    XR_AI.ControlAudit.Record(S.audit.decisions,XR_AI.ControlAudit.Snapshot(npc,data))
    local key=table.concat({data.state or '',data.action or '',data.reason or '',data.execution or '',data.contactResponse or '',tostring(data.agent and data.agent.revision or 0),data.agent and data.agent.plan and data.agent.plan.phase or "",data.tactical and data.tactical.state or ''},'|')
    if S.previous[uid(npc)]~=key then
        S.previous[uid(npc)]=key
        write('decision_change',snap(npc,data))
    end
end
function XR_AI.TelemetryCombat(npc,data,event,action,result,reward)
    if S then write('combat_action',{uid=uid(npc),id=data.id,event=event,action=action,result=result,reward=reward}) end
end
function XR_AI.TelemetryMedical(npc,data,event,patient,extra)
    if S then write('medical',{uid=uid(npc),id=data.id,event=event,patient=actor(patient),detail=extra}) end
end
function XR_AI.TelemetrySpecialization(npc,data,old)
    if S then write("specialization_change",{uid=uid(npc),id=data.id,old=old,new=data.specialization,source=data.specializationSource}) end
end
function XR_AI.TelemetryMembership(npc,data,old,reason)
    if S then write("squad_membership",{uid=uid(npc),id=data.id,old=old,new=data.fixedSquad,mode=data.fixedSquad and "fixed" or "dynamic",reason=reason}) end
end
function XR_AI.TelemetryLeadership(npc,data,old,oldGroup,event)
    if S then write('leadership_change',{uid=uid(npc),id=data.id,event=event or 'role',old=old,role=data.commandRole or 'independent',oldGroup=oldGroup,group=data.commandGroup,preference=data.commandPreference or 'auto',score=XR_AI.Leadership.Score(data)}) end
end
cvars.AddChangeCallback("ai_disabled",function(_,old,new)
    write("pause_change",{old=old,new=new})
end,"XR_AI.TelemetryPause")
local function sample()
    if not S then return end
    local count=0
    for npc,data in pairs(XR_AI.NPCs or {}) do
        if IsValid(npc) and npc:Health()>0 then
            count=count+1
            local v=snap(npc,data)
            XR_AI.ControlAudit.Record(S.audit.samples,v.controlAudit)
            write('snapshot',v)
        end
    end
    local affiliations={}
    for _,p in ipairs(player.GetAll()) do
        local relations={}
        for n,d in pairs(XR_AI.NPCs or {}) do
            if IsValid(n) and n:Health()>0 then relations[#relations+1]={uid=uid(n),id=d.id,disposition=n:Disposition(p)} end
        end
        affiliations[#affiliations+1]={slot=p:EntIndex(),observer=XR_AI.Observer and XR_AI.Observer.Active(p) or false,faction=XR_AI.PlayerFactions.Get(p),squad=XR_AI.PlayerSquads.Snapshot(p),order=XR_AI.PlayerOrders.Snapshot(p),relations=relations}
    end
    write('sample',{players=affiliations,paused=XR_AI.IsPaused(),alive=count,frameTime=engine.TickInterval(),decisions=S.decisions,aiCpuSeconds=S.cpu,factionKnowledge=XR_AI.FactionKnowledge.Snapshot()})
    flush()
end
local function stop(reason)
    if not S then return end
    sample()
    local summary={duration=math.Round(SysTime()-S.start,2),reason=reason,counts=S.counts,decisions=S.decisions,aiCpuSeconds=S.cpu,peakDecisionMs=S.peak*1000,skipped=S.skipped,controlAudit=S.audit,persistentTasks=S.persistentTasks,factionKnowledge=XR_AI.FactionKnowledge.Snapshot()}
    write('summary',summary); flush()
    lastPath=S.path; lastSummary=util.TableToJSON(summary,true)
    S=nil
    print('[XR AI] Telemetry saved: garrysmod/data/'..lastPath)
end
local function start(interval)
    if S then return end
    file.CreateDir('xr_ai'); file.CreateDir('xr_ai/telemetry')
    local base='xr_ai/telemetry/session_'..os.date('%Y%m%d_%H%M%S'); local path=base..'.txt'; local i=0
    while file.Exists(path,'DATA') do i=i+1; path=base..'_'..i..'.txt' end
    file.Write(path,'')
    S={path=path,start=SysTime(),interval=interval,nextSample=0,buffer={},counts={},previous={},decisions=0,cpu=0,peak=0,bytes=0,skipped=0,audit={decisions={},samples={}},persistentTasks={}}
    write('session',{version=XR_AI.Version,map=game.GetMap(),interval=interval,settings=settings(),format='jsonl-v1'})
    sample(); S.nextSample=SysTime()+interval
end
hook.Add('Think','XR_AI.Telemetry',function()
    if not S then return end
    if S.bytes>=32*1024*1024 or SysTime()-S.start>=1800 then stop('limit'); return end
    if SysTime()>=S.nextSample then S.nextSample=SysTime()+S.interval; sample() end
end)
hook.Add('EntityFireBullets','XR_AI.TelemetryShots',function(ent,bullet)
    if not S or not IsValid(ent) then return end
    local shooter=ent
    if ent:IsWeapon() then shooter=ent:GetOwner() end
    if not IsValid(shooter) or not shooter:IsNPC() then return end
    local d=XR_AI.NPCs[shooter]
    if not d then return end
    local w=shooter:GetActiveWeapon()
    write('bullet_emission',{uid=uid(shooter),class=shooter:GetClass(),faction=d.profile.name,weapon=IsValid(w) and w:GetClass() or 'unknown',projectiles=bullet.Num or 1})
end)
hook.Add('PostEntityTakeDamage','XR_AI.TelemetryAppliedDamage',function(ent,dmg,took)
    if not S or not took or not IsValid(ent) then return end
    local a=dmg:GetAttacker()
    if not IsValid(a) or not a:IsNPC() then return end
    local d=XR_AI.NPCs[a]
    if not d then return end
    write('damage_applied_event',{attacker=actor(a),target=actor(ent),faction=d.profile.name,weapon=IsValid(a:GetActiveWeapon()) and a:GetActiveWeapon():GetClass() or 'unknown',targetFaction=XR_AI.NPCs[ent] and XR_AI.NPCs[ent].profile.name or nil,targetNPC=ent:IsNPC(),hostile=a:Disposition(ent)==D_HT,amount=dmg:GetDamage(),bullet=dmg:IsBulletDamage(),hpAfter=ent:Health()})
end)
hook.Add('EntityTakeDamage','XR_AI.TelemetryDamage' ,function(ent,dmg)
    if not S then return end
    local a=dmg:GetAttacker()
    if not XR_AI.NPCs[ent] and not XR_AI.NPCs[a] then return end
    write('damage_attempt',{target=actor(ent),attacker=actor(a),amount=dmg:GetDamage(),hpBefore=ent:Health(),damageType=dmg:GetDamageType()})
end)
hook.Add('OnNPCKilled','XR_AI.TelemetryDeath',function(npc,attacker,inflictor)
    if S and ids[npc] then write('death',{target=actor(npc),attacker=actor(attacker),inflictor=actor(inflictor)}) end
end)
hook.Add('EntityRemoved','XR_AI.TelemetryRemove',function(ent)
    if S and ids[ent] then write('removed',{uid=ids[ent]}) end
end)
hook.Add('ShutDown','XR_AI.TelemetryStop',function() stop('shutdown') end)
for key in pairs(settings()) do
    cvars.AddChangeCallback('xr_ai_'..key,function(name,old,new)
        write('setting',{name=name,old=old,new=new})
    end,'XR_AI.Telemetry')
end
util.AddNetworkString('XR_AI_TelemetryCommand')
util.AddNetworkString('XR_AI_TelemetryState')
local function reply(ply)
    net.Start('XR_AI_TelemetryState'); net.WriteBool(S~=nil); net.WriteString(S and S.path or lastPath or ''); net.WriteString(lastSummary or ''); net.Send(ply)
end
net.Receive('XR_AI_TelemetryCommand',function(len,ply)
    if not IsValid(ply) or not ply:IsAdmin() or len>32 then return end
    if (ply.XRTelemetryNext or 0)>RealTime() then return end
    ply.XRTelemetryNext=RealTime()+0.25
    local cmd=net.ReadUInt(2)
    if cmd==1 then local interval=({0.5,1,2,5})[net.ReadUInt(2)+1]; start(interval)
    elseif cmd==2 then stop('manual') end
    reply(ply)
end)

-- Local diagnostic recording only, restricted to this addon.
function XR_AI.TelemetryLuaError(err,realm,stack,name)
    if not S then return end
    local msg=tostring(err or '')
    local frames={}
    local related=msg:find('xr_ai/',1,true) or msg:find('xr_advanced_ai',1,true) or tostring(name or ''):lower():find('xr advanced ai',1,true)
    for _,frame in ipairs(type(stack)=='table' and stack or {}) do
        if type(frame)=='table' then
            local path=tostring(frame.File or '')
            if path:find('xr_ai/',1,true) or path:find('xr_advanced_ai',1,true) then related=true end
            if #frames<32 then frames[#frames+1]={file=path:sub(1,512),line=tonumber(frame.Line) or -1,func=tostring(frame.Function or ''):sub(1,256)} end
        end
    end
    if not related then return end
    write('lua_error',{message=msg:sub(1,8192),realm=realm,stack=frames,addon=tostring(name or ''):sub(1,256)})
end
hook.Add('OnLuaError','XR_AI.TelemetryLuaError',function(err,realm,stack,name)
    pcall(XR_AI.TelemetryLuaError,err,realm,stack,name)
end)
hook.Add('OnClientLuaError','XR_AI.TelemetryClientLuaError',function(err,ply,stack,name)
    pcall(XR_AI.TelemetryLuaError,err,'client',stack,name)
end)

function XR_AI.TelemetryBuilder(npc,data,batch,row)
    write("builder_spawn",{uid=uid(npc),id=data.id,batch=batch,configuration=row,snapshot=snap(npc,data)})
end

function XR_AI.TelemetrySquad(g,event,detail)
    write("squad_task",{group=g.id,event=event,detail=detail})
end

function XR_AI.TelemetryMovement(npc,data,result,detail)
    if not S then return end
    local m=S.audit.movement or {}; S.audit.movement=m
    m[result]=(m[result] or 0)+1
    local taskID=data.issuedPersistentTask
    local t=data.persistentTask
    if not data.issued and data.action=='REGROUP' and t and data.actionEvent==t.event then taskID=t.id end
    write('movement',{uid=uid(npc),id=data.id,action=data.issuedAction or data.action,result=result,detail=detail,persistentTaskID=taskID})
end

function XR_AI.TelemetryPlayerFaction(p,old,new)
    if S then write('player_faction',{slot=p:EntIndex(),old=old,new=new}) end
end

function XR_AI.TelemetryPlayerSquad(p,old,new,reason)
    if S then write("player_squad",{slot=p:EntIndex(),old=old or "",new=new or "",reason=reason}) end
end

function XR_AI.TelemetryPlayerOrder(p,event,order)
 if S then write("player_order",{slot=p:EntIndex(),event=event,order=order}) end
end

function XR_AI.TelemetryPlayerCommand(p,id,event,detail)
 if S then write('player_command',{slot=IsValid(p) and p:EntIndex() or nil,group=id,event=event,detail=detail}) end
end

function XR_AI.TelemetryObserver(p,id,event,detail)
 if S then write("observer",{slot=IsValid(p) and p:EntIndex() or nil,group=id,event=event,detail=detail}) end
end

function XR_AI.TelemetryPOI(event,detail)
 if S then write('poi',{event=event,detail=detail}) end
end

function XR_AI.TelemetrySandbox(event,detail)
    write('sandbox',{event=event,detail=detail})
end

function XR_AI.TelemetryPersistentTask(npc,d,t)
    if not S then return end
    local p=t.event.pos
    S.persistentTasks[t.status]=(S.persistentTasks[t.status] or 0)+1
    write('persistent_task',{uid=uid(npc),id=d.id,taskID=t.id,group=t.group,kind=t.key,status=t.status,result=t.result,failures=t.failures,attempts=t.attempts,target={x=p.x,y=p.y,z=p.z}})
end

function XR_AI.TelemetryKnowledge(event,detail)
    write("faction_knowledge",{event=event,detail=detail})
end
