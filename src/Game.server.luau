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
    if p and Inventory.settle(user.profile,p) then user.changed=false;save(user) end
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
    local user={id=serial,budget=30,last=0,ui=false,profile=Inventory.read(A),key="u"..player.UserId}
    users[player]=user
    if store and player.UserId>0 then
        user.loading=true
        task.spawn(function()
            local ok,data=pcall(function() return store:GetAsync(user.key) end)
            if ok then user.profile=Inventory.read(A,data);user.online=true end
            user.loading=false
        end)
    end
end
Players.PlayerAdded:Connect(connect)
for _,player in Players:GetPlayers() do connect(player) end
Players.PlayerRemoving:Connect(function(player)
    local state=users[player]
    if state then finish(state);match:remove(state.id);users[player]=nil end
end)
cmd.OnServerEvent:Connect(function(player,op,x,z)
    local user=users[player]
    if not user or type(op)~="string" then return end
    local now=match.time
    user.budget=math.min(30,user.budget+(now-user.last)*25)
    user.last=now
    local cost=if op=="go" then 2 else 1
    if user.budget<cost then return end
    user.budget-=cost
    if op=="hello" then user.ui=true
    elseif op=="join" then
        user.ui=true
        if not user.loading and A.validGear(x,z) and table.find(user.profile.owned,z) then
            if match.phase=="results" then for _,u in users do settle(u) end end
            if match:join(user.id,player.DisplayName,x,z) then
                user.profile.class,user.profile.item=x,z
                user.changed=true
            end
        end
    elseif op=="portal" then
        if sandbox then match:command(user.id,"portal") end
    elseif op=="skill" or op=="focus" or op=="flask" then
        local ok,reason=match:command(user.id,op,x,z)
        if ok==false then out:FireClient(player,false,reason) end
    elseif op=="go" then match:command(user.id,op,x,z) end
end)

local function send()
    local t=match.time
    local states={}
    for id,p in match.people do
        states[id]={id=id,name=p.name,class=p.class,x=p.x,z=p.z,fx=p.fx,fz=p.fz,hp=p.hp,max=p.max,
            kills=p.kills,deaths=p.deaths,lives=A.livesLeft(p),dead=p.dead,moving=p.moving,safe=p.safe,stun=p.stun,
            rage=p.rage,hide=p.hide,wind=p.wind,shield=p.shield,ward=p.ward,extract=p.extract,out=p.out,missed=p.missed,interrupted=p.interrupted,mute=p.mute,slow=p.slow}
    end
    local ending=match.closed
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
        out:FireClient(player,{id=user.id,phase=match.phase,practice=match.practice,t=t,
            finish=match.untilTime,round=match.round,actors=list,fx=events,zones=match.zones,
            profile=user.profile,loading=user.loading,sandbox=sandbox,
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
