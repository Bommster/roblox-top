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
local out={FireClient=function(_,p,data) if data then inbox[p]=data end end}
local deps={Arena=A,Simulation=Sim,Command={OnServerEvent=events},Snapshot=out}
function deps:WaitForChild(name) return assert(self[name]) end
local services={Players=players,ReplicatedStorage=deps,RunService={Heartbeat=clock}}
local env={game={GetService=function(_,k) return assert(services[k]) end},script={Parent=deps},require=function(x) return x end}
lua.load(fs.readFile("src/Game.server.luau"),{environment=env})()
local a,b={DisplayName="Blue"},{DisplayName="Red"}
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
tick(1)
assert(find(b).hp==find(b).max-28 and inbox[a].target==-1)
for i=1,250 do events:Fire(b,"skill",3,idA) end
tick(3)
assert(find(a).hp>0)
tick(4460)
assert(inbox[a].phase=="results" and inbox[b].result==inbox[a].result)
tick(200)
assert(inbox[a].phase=="fight" and find(a).kills==0)
events:Fire(a,"go",3,0);events:Fire(b,"go",-3,0)
tick(53)
events:Fire(a,"skill",1);tick(1)
assert(#inbox[b].actors==1 and find(a).hide>inbox[b].t)
events:Fire(b,"flask",60,0);tick(1)
assert(#inbox[b].zones==0 and inbox[b].cd[4]==0 and #inbox[b].actors==1)
events:Fire(b,"flask",2,0);tick(1)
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
print("PASS server with simulated endpoints · privacy, combat, result, rematch and disconnect")
