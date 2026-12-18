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
local function connect(player)
    if users[player] then return end
    serial+=1
    users[player]={id=serial,budget=30,last=0,ui=false}
end
Players.PlayerAdded:Connect(connect)
for _,player in Players:GetPlayers() do connect(player) end
Players.PlayerRemoving:Connect(function(player)
    local state=users[player]
    if state then match:remove(state.id);users[player]=nil end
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
        match:join(user.id,player.DisplayName,x,z)
    elseif op=="skill" or op=="focus" or op=="flask" then
        local ok,reason=match:command(user.id,op,x,z)
        if ok==false then out:FireClient(player,false,reason) end
    else match:command(user.id,op,x,z) end
end)

local function send()
    local t=match.time
    local states={}
    for id,p in match.people do
        states[id]={id=id,name=p.name,class=p.class,x=p.x,z=p.z,fx=p.fx,fz=p.fz,hp=p.hp,max=p.max,
            kills=p.kills,deaths=p.deaths,dead=p.dead,moving=p.moving,safe=p.safe,stun=p.stun,
            rage=p.rage,hide=p.hide,mute=p.mute,slow=p.slow}
    end
    for player,user in users do
        if not user.ui then continue end
        local p=match.people[user.id]
        local list,events,ranking={},{},{}
        local function shown(id) return id==user.id or (states[id] and states[id].hide<=t) end
        for id,data in states do
            if shown(id) then table.insert(list,data) end
            table.insert(ranking,{id=id,name=data.name,kills=data.kills,deaths=data.deaths})
        end
        for _,e in match.events do
            if shown(e.actor) and (e.kind=="kill" or shown(e.other)) then table.insert(events,e) end
        end
        out:FireClient(player,{id=user.id,phase=match.phase,practice=match.practice,t=t,
            finish=match.untilTime,round=match.round,actors=list,fx=events,zones=match.zones,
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
