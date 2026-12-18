-- Two in-memory endpoints, actual production Game.server + Simulation.
-- This catches event wiring and privacy regressions without uploading a game.
local lua=require("@lune/luau")
local fs=require("@lune/fs")
local Sim=require("../src/Simulation")
local A=require("../src/Arena")
local function signal()
    local s={}
    function s:Connect(handler) self.fn=handler end
    function s:Fire(...) self.fn(...) end
    return s
end
local inbox={}
local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function()return {} end}
local events=signal()
local clock=signal()
local out={FireClient=function(_,p,data) if data then
    if data.docked and not data.profile and inbox[p] then data.profile=inbox[p].profile end
    inbox[p]=data
end end}
local deps={Market=require("../src/Market"),Inventory=require("../src/Inventory"),Arena=A,Simulation=Sim,Command={OnServerEvent=events},Snapshot=out}
function deps:WaitForChild(name) return assert(self[name]) end
local services={Players=players,ReplicatedStorage=deps,RunService={Heartbeat=clock,IsStudio=function()return true end}}
local env={game={GameId=0,BindToClose=function()end,GetService=function(_,k) return assert(services[k]) end},script={Parent=deps},require=function(x) return x end}
lua.load(fs.readFile("src/Game.server.luau"),{environment=env})()
local a,b={DisplayName="Blue",UserId=100},{DisplayName="Red",UserId=200}
local function tick(n)
    for _=1,n do clock:Fire(1/15) end
end
local function find(player)
    local packet=inbox[player]
    for _,v in packet.actors do if v.id==packet.id then return v end end
    error("Player missing")
end
players.PlayerAdded:Fire(a)
events:Fire(a,"hello")
events:Fire(a,"join","Corsair",6);tick(1);assert(inbox[a].docked)
events:Fire(a,"join","Corsair",1)
tick(120)
assert(inbox[a].practice and #inbox[a].actors==2)
players.PlayerAdded:Fire(b)
events:Fire(b,"join","Gunslinger",2)
tick(1)
assert(not inbox[b].practice and #inbox[a].actors==2 and not inbox[a].practice)
assert(inbox[a].round==inbox[b].round and inbox[a].phase=="ready")
local idA,idB=inbox[a].id,inbox[b].id
tick(77)
events:Fire(b,"focus","nearest");events:Fire(b,"skill",3);tick(1)
assert(inbox[b].target==-1 and inbox[b].cd[3]==0 and not inbox[b].pending)
events:Fire(b,"focus",idA);tick(1);assert(inbox[b].target==idA)
events:Fire(a,"skill",1);tick(1)
assert(find(a).wind and #inbox[b].actors==2)
tick(5)
assert(#inbox[b].actors==1 and inbox[b].target==-1 and #inbox[a].actors==2)
tick(38)
assert(#inbox[b].actors==2)
events:Fire(a,"go",3,0);events:Fire(b,"go",-3,0)
tick(51)
assert(find(a).hp==find(a).max and find(b).hp==find(b).max)
events:Fire(b,"focus",idA)
events:Fire(b,"go",-13,0)
tick(16)
assert(find(a).hp==find(a).max-14 and inbox[b].target==-1)
events:Fire(a,"skill",3,idB)
tick(8)
assert(find(b).hp==find(b).max-28 and inbox[a].target==-1)
for i=1,250 do events:Fire(b,"skill",3,idA) end
tick(3)
assert(find(a).hp>0)
tick(4460)
assert(inbox[a].phase=="results" and inbox[b].result==inbox[a].result)
events:Fire(a,"join","Corsair",1)
events:Fire(b,"join","Gunslinger",2)
tick(200)
assert(inbox[a].phase=="fight" and find(a).kills==0)
events:Fire(a,"go",3,0);events:Fire(b,"go",-3,0)
tick(53)
events:Fire(a,"skill",1);tick(5)
assert(#inbox[b].actors==1 and find(a).hide>inbox[b].t)
events:Fire(b,"flask",60,0);tick(1)
assert(#inbox[b].zones==0 and inbox[b].cd[4]==0 and #inbox[b].actors==1)
events:Fire(b,"flask",2,0);tick(1)
assert(find(b).wind and #inbox[b].zones==0)
tick(7)
assert(#inbox[b].actors==2 and #inbox[b].zones==1)
assert(inbox[b].target==-1 and find(a).hp==find(a).max-8)
assert(inbox[b].zones[1].x==2 and inbox[b].cd[4]>inbox[b].t)
for _,client in {a,b} do
    local reveal=false
    for _,v in inbox[client].fx do
        if v.kind=="reveal" and v.actor==idB and v.other==idA then reveal=true end
    end
    assert(reveal)
end
print("PASS two clients: private stealth, rejected ground order, synchronized reveal")
players.PlayerRemoving:Fire(b)
tick(1)
assert(inbox[a].practice and #inbox[a].actors==2)
events:Fire(a,"portal");tick(1)
local portal=inbox[a].portal
assert(portal)
events:Fire(a,"go",portal.x,portal.z);tick(38)
assert(inbox[a].docked and inbox[a].profile.last.won and #inbox[a].profile.owned>2)
print("PASS server inventory: unauthorized equipment refused, extraction banked")
print("PASS server with simulated endpoints · privacy, combat, result, rematch and disconnect")

-- Start a clean, unpublished session and trade using only public RemoteEvent verbs.
lua.load(fs.readFile("src/Game.server.luau"),{environment=env})()
for _,pl in {a,b} do
    players.PlayerAdded:Fire(pl)
    events:Fire(pl,"hello")
end
tick(2)
local function command(pl,...)
    events:Fire(pl,...)
    tick(2)
end
local function profile(pl) return inbox[pl].profile end
local function trade(pl) return inbox[pl].trade end
local function buy(pl,id) command(pl,"buy",id,profile(pl).rev) end
buy(a,8);buy(b,26)
assert(#profile(a).pack==1 and profile(a).gold==20)
local sword,arch=profile(a).pack[1].uid,profile(b).pack[1].uid
command(a,"equip","Gunslinger",sword)
assert(profile(a).class=="Corsair")
command(a,"equip","Corsair",sword)
command(a,"sell",sword,profile(a).rev)
assert(profile(a).gold==20)
command(a,"equip","Corsair","@7")
command(a,"invite",inbox[b].id)
assert(trade(b).incoming and not trade(a).open)
command(b,"accept",trade(b).rev)
local session=trade(a).session
assert(session==trade(b).session)
events:Fire(a,"edit",session,sword)
events:Fire(b,"edit",session,arch)
for i=1,5 do
    events:Fire(a,"edit",session,5)
    events:Fire(b,"edit",session,5)
end
tick(2)
assert(trade(a).mine.gold==20 and trade(b).mine.gold==20)
assert(trade(a).mine.uid==sword and trade(b).mine.uid==arch and not trade(a).theirs.uid)
for i=1,3 do
    events:Fire(a,"edit",session,-5)
    events:Fire(b,"edit",session,-5)
end
tick(2)
assert(trade(a).mine.gold==5 and trade(b).mine.gold==5)
local rev=trade(b).rev
for _,bad in {sword,"@25",-3,21,0/0,{uid=arch,gold=5}} do
    command(b,"edit",session,bad)
    assert(trade(a).rev==rev)
end
command(a,"lock",rev);command(b,"lock",rev);command(a,"confirm",rev)
assert(profile(a).pack[1].uid==sword and trade(a).mine.confirmed)
command(b,"edit",session,-5)
assert(trade(b).mine.uid==arch and trade(b).mine.gold==0)
assert(not trade(a).mine.locked and not trade(a).mine.confirmed)
command(b,"confirm",rev)
assert(profile(a).gold==20)
rev=trade(a).rev
command(a,"lock",rev);command(b,"lock",rev)
command(b,"confirm",rev);command(a,"confirm",rev);command(a,"confirm",rev)
assert(not trade(a) and profile(a).gold==15 and profile(b).gold==25)
assert(profile(a).pack[1].uid==arch and profile(b).pack[1].uid==sword)
command(b,"sell",sword,profile(b).rev);assert(profile(b).gold==65)
command(b,"sell",sword,profile(b).rev);assert(profile(b).gold==65)
command(a,"invite",inbox[b].id);command(b,"accept",trade(b).rev)
assert(trade(a).session~=session)
command(a,"edit",session,5)
assert(trade(a).mine.gold==0)
command(a,"edit",trade(a).session,arch)
command(a,"edit",trade(a).session,"")
assert(trade(a).mine.uid=="" and not trade(b).theirs.def)
players.PlayerRemoving:Fire(b);tick(1)
assert(not trade(a))
players.PlayerAdded:Fire(b);command(b,"hello");assert(profile(b).gold==65)
command(a,"invite",inbox[b].id);tick(390);assert(not trade(a))
command(a,"queue");command(b,"queue")
command(a,"equip","Gunslinger",arch)
assert(inbox[a].waiting==2 and inbox[a].queued)
tick(240)
assert(#inbox[a].actors==5 and find(a).mods.weapon=="Longbow" and not inbox[a].queued)
command(a,"equip","Corsair","@7");assert(find(a).class=="Gunslinger")
print("PASS market: offers, stale approvals, double confirm, conservation, resale, reconnect, timeout, 2+3 queue")
-- Exercise the same storage adapter with an in-memory replacement for Roblox.
-- No Studio API permissions or live accounts are involved.
local records,attempts={},0
local db={}
function db:GetAsync(key)
    if key=="u999" then error("temporary read failure") end
    return records[key]
end
function db:UpdateAsync(key,transform)
    attempts+=1
    if attempts==1 then error("temporary write failure") end
    records[key]=transform(records[key])
end
local isStudio=false
env.game.GameId=88
env.task={spawn=function(fn) fn() end,wait=function()end}
services.RunService.IsStudio=function()return isStudio end
services.DataStoreService={GetDataStore=function(_,name)
    assert(name==(if isStudio then "HarborTest_v1" else "Harbor_v1"))
    return db
end}
local function server()
    lua.load(fs.readFile("src/Game.server.luau"),{environment=env})()
    players.PlayerAdded:Fire(a)
    events:Fire(a,"hello");tick(1)
end
server()
events:Fire(a,"join","Stormcaller",2)
tick(80)
events:Fire(a,"portal")
tick(1)
assert(not inbox[a].sandbox and not inbox[a].portal,"live player invoked test shortcut")
players.PlayerRemoving:Fire(a)
assert(attempts==2 and records.u100.class=="Stormcaller" and records.u100.item==2)
server()
assert(inbox[a].profile.item==2 and inbox[a].profile.class=="Stormcaller")
local broken={UserId=999,DisplayName="FailedRead"}
players.PlayerAdded:Fire(broken)
events:Fire(broken,"join","Corsair",1)
tick(1)
assert(inbox[broken].storage=="Solo esta sesión")
players.PlayerRemoving:Fire(broken)
assert(records.u999==nil)
isStudio=true
server()
events:Fire(a,"join","Tidekeeper",1)
tick(80)
events:Fire(a,"portal")
tick(1)
local exit=inbox[a].portal
assert(exit and inbox[a].sandbox)
events:Fire(a,"go",exit.x,exit.z)
tick(47)
assert(records.u100.last.won and records.u100.last.items[1]==3)
players.PlayerRemoving:Fire(a)
server()
assert(table.find(inbox[a].profile.owned,3) and inbox[a].profile.last.won)
events:Fire(a,"join","Tidekeeper",3)
tick(1)
assert(find(a).max==168 and find(a).class=="Tidekeeper")
print("PASS simulated storage: live portal blocked, retry, read failure, extraction, reconnect, equip")
-- Complete an actual 5-life match solely through the two players' remotes.
server()
players.PlayerAdded:Fire(b)
events:Fire(a,"join","Corsair",1)
events:Fire(b,"join","Gunslinger",2)
tick(80)
for death=1,5 do
    events:Fire(a,"focus",inbox[b].id)
    for _=1,360 do
        tick(1)
        if find(b).hp==0 then break end
    end
    assert(find(b).deaths==death and find(b).lives==5-death and find(a).lives==5)
    if death<5 then
        tick(80)
        assert(find(b).hp>0 and not inbox[b].docked)
    end
end
assert(inbox[b].docked and inbox[b].wait and inbox[b].profile.last.eliminated)
assert(find(b).hp==0 and inbox[a].portal and not inbox[a].docked)
events:Fire(b,"join","Tidekeeper",1)
tick(60)
assert(inbox[b].docked and find(b).class=="Gunslinger")
local gate=inbox[a].portal
events:Fire(a,"go",gate.x,gate.z)
tick(200)
assert(inbox[a].profile.last.won and not inbox[b].wait and inbox[b].profile.last.eliminated)
events:Fire(b,"join","Tidekeeper",1)
tick(1)
assert(find(b).lives==5 and find(b).class=="Tidekeeper" and not inbox[b].docked)
print("PASS fifth death through player commands, waiting at the dock, last survivor extracts, fresh lives")
