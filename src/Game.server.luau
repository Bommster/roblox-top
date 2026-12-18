-- The client sends intent only. Actors are rendered locally, never simulated
-- by player-owned network physics. Match state and hit tests stay on this host.
local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local RS=game:GetService("ReplicatedStorage")
local A=require(RS:WaitForChild("Arena"))
local Sim=require(script.Parent:WaitForChild("Simulation"))
local cmd=RS:WaitForChild("Command")
local out=RS:WaitForChild("Snapshot")
local match=Sim.new()
local serial=0
local users={}
local Inventory=require(script.Parent:WaitForChild("Inventory"))
local run=game:GetService("RunService")
local sandbox=run:IsStudio() or game.GameId==0
local store
if game.GameId~=0 then
    local ok,db=pcall(function()
        return game:GetService("DataStoreService"):GetDataStore(if sandbox then "HarborTest_v1" else "Harbor_v1")
    end)
    if ok then store=db end
end
local queueEnd=nil
local function docked(u)
    local p=match.people[u.id]
    return not p or p.out
end
local function queueSize()
    local n=0
    for _,u in users do if u.queued then n+=1 end end
    return n
end
local function free()
    return match.phase=="waiting" or match.phase=="results"
end
local function embark(player,u)
    local p=u.profile
    if match:join(u.id,player.DisplayName,p.class,p.item,A.loadout(p,p.class)) then
        match:treasure()
        u.changed=true
        return true
    end
    return false
end
local function available(u)
    return docked(u) and not u.queued and not u.loading and u.ui
end
local market=require(script.Parent:WaitForChild("Market"))(A,Inventory,available)
local session={}
local writes=0
local function save(user)
    if not user.online then return end
    user.dirty=true
    if user.saving then return end
    user.saving=true
    writes+=1
    task.spawn(function()
        while user.dirty do
            user.dirty=false
            local profile=Inventory.read(A,user.profile)
            local ok=false
            for attempt=1,3 do
                ok=pcall(function()
                    store:UpdateAsync(user.key,function(old)
                        return Inventory.merge(A,profile,old)
                    end)
                end)
                if ok then break end
                task.wait(attempt)
            end
            user.failed=not ok
        end
        user.saving=false
        writes-=1
    end)
end
local function settle(user)
    local p=match.people[user.id]
    if p and Inventory.settle(user.profile,p,A) then user.changed=false;save(user) end
end
local function finish(user)
    settle(user)
    if user.failed or user.changed then save(user) end
end
game:BindToClose(function()
    for _,u in users do finish(u) end
    local stop=os.clock()+24
    while writes>0 and os.clock()<stop do task.wait(0.1) end
end)
local function connect(player)
    if users[player] then return end
    serial+=1
    local user={id=serial,budget=30,last=0,ui=false,profile=Inventory.read(A,nil,"u"..player.UserId),key="u"..player.UserId}
    user.name=player.DisplayName.." #"..serial
    users[player]=user
    if not store and session[user.key] then user.profile=session[user.key] end
    if store and player.UserId>0 then
        user.loading=true
        task.spawn(function()
            local ok,data=pcall(function() return store:GetAsync(user.key) end)
            if ok then user.profile=Inventory.read(A,data,user.key);user.online=true end
            user.loading=false
        end)
    end
end
Players.PlayerAdded:Connect(connect)
for _,player in Players:GetPlayers() do connect(player) end
Players.PlayerRemoving:Connect(function(player)
    local state=users[player]
    if state then
        market.cancel(state,match.time)
        finish(state)
        if not store then session[state.key]=state.profile end
        match:remove(state.id);users[player]=nil
    end
end)
local function launch()
    if not queueEnd then return end
    if queueSize()==0 then queueEnd=nil;return end
    if not free() or (match.time<queueEnd and queueSize()<5) then return end
    for _,u in users do settle(u) end
    for pl,u in users do
        if u.queued then
            u.queued=nil
            assert(embark(pl,u))
        end
    end
    match:fill()
    queueEnd=nil
end
cmd.OnServerEvent:Connect(function(player,op,x,z)
    local user=users[player]
    if not user or type(op)~="string" then return end
    local now=match.time
    user.budget=math.min(30,user.budget+(now-user.last)*25)
    user.last=now
    local cost=if op=="go" then 2 else 1
    if user.budget<cost then return end
    user.budget-=cost
    if op=="hello" then user.ui=true;user.sent=nil
    elseif op=="buy" or op=="sell" or op=="invite" or op=="cancel" or op=="accept" or op=="offer" or op=="lock" or op=="confirm" then
        market.handle(user,op,x,z,users,now)
    elseif user.trade then return
    elseif op=="equip" then
        if docked(user) and not user.loading and Inventory.select(A,user.profile,x,z) then user.changed=true end
    elseif op=="queue" then
        if not docked(user) or user.loading then return end
        if user.queued then user.queued=nil
        elseif queueSize()<5 then
            user.queued=true
            queueEnd=queueEnd or (match.time+15)
        end
    elseif op=="join" then
        user.ui=true
        if user.loading or user.queued or not docked(user) or queueSize()>0 then return end
        if not free() and (match.closed or match.filled) then return end
        if match.phase=="results" then for _,u in users do settle(u) end end
        if x==nil or Inventory.accessory(A,user.profile,x,z) then embark(player,user) end
    elseif op=="portal" then
        if sandbox then match:command(user.id,"portal") end
    elseif op=="skill" or op=="focus" or op=="flask" then
        local ok,reason=match:command(user.id,op,x,z)
        if ok==false then out:FireClient(player,false,reason) end
    elseif op=="go" then match:command(user.id,op,x,z) end
end)

local function send()
    local t=match.time
    launch()
    local states={}
    for id,p in match.people do
        states[id]={mods=p.mods,id=id,name=p.name,class=p.class,x=p.x,z=p.z,fx=p.fx,fz=p.fz,hp=p.hp,max=p.max,
            kills=p.kills,deaths=p.deaths,lives=A.livesLeft(p),dead=p.dead,moving=p.moving,safe=p.safe,stun=p.stun,
            rage=p.rage,hide=p.hide,wind=p.wind,shield=p.shield,ward=p.ward,extract=p.extract,out=p.out,missed=p.missed,interrupted=p.interrupted,mute=p.mute,slow=p.slow}
    end
    local ending=match.closed or match.filled
    for player,user in users do
        settle(user)
        if not user.ui then continue end
        local p=match.people[user.id]
        local list,events,ranking={},{},{}
        local function shown(id) return id==user.id or (states[id] and states[id].hide<=t) end
        for id,data in states do
            if shown(id) then table.insert(list,data) end
            table.insert(ranking,{id=id,name=data.name,kills=data.kills,deaths=data.deaths,lives=data.lives,out=data.out,class=data.class})
        end
        for _,e in match.events do
            if shown(e.actor) and (e.kind=="kill" or shown(e.other)) then table.insert(events,e) end
        end
        local trade,peers
        if docked(user) then
            trade=market.view(user,t)
            if not trade and not user.online then
                peers={}
                for _,v in users do
                    if user~=v and available(v) and not v.online and not v.trade then table.insert(peers,{id=v.id,name=v.name}) end
                end
                table.sort(peers,function(a,b)return a.id<b.id end)
            end
        end
        local profile
        if docked(user) and not user.loading then
            if user.sent~=user.profile.rev or user.sentAt+2<=t then
                profile=user.profile;user.sent=profile.rev;user.sentAt=t
            end
        else user.sent=nil end
        out:FireClient(player,{id=user.id,trade=trade,peers=peers,
            notice=if user.noticeEnd and user.noticeEnd>t then user.notice else nil,phase=match.phase,practice=match.practice,t=t,
            finish=match.untilTime,round=match.round,actors=list,fx=events,zones=match.zones,
            profile=profile,
            queued=user.queued,waiting=queueSize(),queueEnd=queueEnd,arenaBusy=not free(),
            loading=user.loading,sandbox=sandbox,
            storage=if user.loading then "Cargando…" elseif user.failed then "Error al guardar" elseif user.saving then "Guardando…" elseif user.online then "Guardado en Roblox" else "Solo esta sesión",
            docked=not p or p.out,wait=ending and (not p or p.out) and match.phase~="results",portal=match.portal,
            loot=match.loot,bag=p and p.bag,found=p and p.found,
            follow=p and p.follow,pending=p and p.pending,buffer=p and p.buffer,attack=p and p.attack,cd=if p then p.cd else {},target=if p and p.locked and shown(p.target) then p.target else -1,
            ranking=ranking,result=match.result})
    end
    table.clear(match.events)
end
local elapsed,steps=0,0
game:GetService("RunService").Heartbeat:Connect(function(dt)
    elapsed+=math.min(dt,0.25)
    while elapsed>=A.tick do
        elapsed-=A.tick
        match:step(A.tick)
        steps+=1
    end
    if steps>=2 then send();steps=0 end
end)
print("[Harbor] Server ready")
