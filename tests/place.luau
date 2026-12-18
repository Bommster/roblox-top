-- Load the finished file, compare production code, smoke-test UI state
-- transitions and export the geometry for the account-free practice preview.
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local lua=require("@lune/luau")
local json=require("@lune/serde")
local place=r.deserializePlace(fs.readFile("Roblox TOP.rbxl"))
local world=place.Workspace
local shared=place.ReplicatedStorage
local client=place.StarterPlayer.StarterPlayerScripts
local server=place.ServerScriptService
local A=require("../src/Arena")
assert(world.CurrentCamera:IsA("Camera"))
assert(shared.Command:IsA("RemoteEvent") and shared.Snapshot:IsA("RemoteEvent"))
assert(not server.Game.Disabled and not client.Play.Disabled)
assert(not shared:FindFirstChild("TradeTestStep") and not client:FindFirstChild("TradeTest"))
assert(require("../src/Inventory").read(A,nil,"fresh").gold==120)
local function check(object,path)
    local original=fs.readFile("src/"..path..".luau"):gsub("\r\n","\n")
    assert(object.Source:gsub("\r\n","\n")==original,path.." differs in rbxl")
end
check(client.Motion,"Motion");check(shared.Arena,"Arena");check(client.Play,"Play.client");check(client.Look,"Look")
check(client.HUD,"HUD");check(server.Simulation,"Simulation");check(server.Game,"Game.server")
check(server.Inventory,"Inventory");check(server.Market,"Market");check(client.Dock,"Dock")
local data={stage={},rigs={},arena={classes=A.classes,items=A.items,channel=A.channel,lives=A.lives,keys=A.keys,skillPad=A.skillPad,cursor=A.cursor},cover=A.cover,flask=A.Gunslinger.skills[4],width=A.width,depth=A.depth}
local function shape(p)
    local arr={p.CFrame:GetComponents()}
    for i,n in arr do arr[i]=math.round(n*10000)/10000 end
    return {color=p.Color:ToHex(),size={p.Size.X,p.Size.Y,p.Size.Z},cf=arr,shape=p.Shape.Name}
end
for _,p in world.Harbor:GetDescendants() do
    if p:IsA("BasePart") then
        assert(p.Anchored)
        local entry=shape(p)
        if p.Parent.Parent==world.Harbor.Cover then entry.group=p.Parent.Name end
        table.insert(data.stage,entry)
    end
end
assert(#data.stage>1000)
for i,b in A.cover do
    local g=world.Harbor.Cover:FindFirstChild("Cover"..i)
    local base=if b[5]=="house" then g.Masonry else g.Base
    assert(base.Size.X==b[3] and base.Size.Z==b[4] and base.CFrame.X==b[1] and base.CFrame.Z==b[2])
end
for _,s in A.spawns do assert(A.clear(s[1],s[2],A.radius)) end
local env={game=place,workspace=world,Vector3=r.Vector3,Vector2=r.Vector2,Color3=r.Color3,UDim=r.UDim,UDim2=r.UDim2,
    CFrame=r.CFrame,Instance=r.Instance,Enum=r.Enum,require=function(mod) assert(mod==shared.Arena);return A end}
local Motion=lua.load(client.Motion.Source)()
env.script={Parent={WaitForChild=function(_,k) assert(k=="Motion");return Motion end}}
env.require=function(v) assert(v==Motion);return v end
local look=lua.load(client.Look.Source,{environment=env})()
env.require=function(mod) assert(mod==shared.Arena);return A end
local fighters={}
for i,class in A.classes do
    local a={id=i,name=class,class=class,x=0,z=0,fx=0,fz=-1,hp=120,max=165,stun=0,mute=0,hide=0,rage=0,safe=0,slow=0,kills=0,deaths=0}
    local v=look.new(a,i==1)
    look.step(v,a,false,1,0.02)
    assert(#v.bits>=32)
    local pieces={}
    for _,bit in v.bits do
        local entry=shape(bit.part)
        entry.joint=bit.limb
        table.insert(pieces,entry)
    end
    data.arena[class]=A[class]
    data.rigs[class]=pieces
    a.hp=0;look.step(v,a,false,1.05,0.05);assert(v.model.Parent==nil)
    a.hp=120;look.step(v,a,true,1.1,0.05);assert(v.model.Parent)
    table.insert(fighters,a)
end
print("PASS rbxl: camera, remotes, scripts, cover,",#data.stage,"anchored parts and all four pirate rigs")
-- Run the production pose and segment renderers, including vertical and
-- horizontal strokes, without creating marketplace dependencies.
data.arena.variants=A.variants
data.arena.starters=A.starters
data.arena.defaults=A.defaults
data.arena.prices=A.prices
data.arena.slots=A.slots
data.arena.labels=A.labels
for _,id in A.starters do
    local d=A.items[id]
    if d.slot~="Weapon" then continue end
    local base=A.loadout({},d.class)
    base.Weapon=id
    local a={class=d.class,id=100+id,name=d.name,mods=A.stats(d.class,base),x=0,z=0,fx=0,fz=-1,hp=100,max=100,hide=0,stun=0,rage=0,mute=0,slow=0,safe=0}
    local rig=look.new(a,true)
    look.step(rig,a,false,0,.1)
    local pieces={}
    for _,part in rig.bits do
        local bit=shape(part.part)
        bit.joint=part.limb
        table.insert(pieces,bit)
    end
    data.rigs[d.name]=pieces
    if d.name=="Longbow" then
        table.insert(fighters,a)
        a.id=#fighters
    end
    rig.model:Destroy()
end
local rigs={}
for id,fighter in fighters do rigs[id]=look.new(fighter,id==1) end
local t=1
for id,fighter in fighters do
    for index=0,4 do
        local k=if index==0 then "swing" else "skill"
        local event={actor=id,other=if id==1 then 2 else 1,kind=k,n=index,x=0,z=0,u=if id==1 then 5 else 14,v=1}
        if index>0 then
            local wind=A.spec(fighter).skills[index].wind
            fighter.wind={i=index,start=t,finish=t+wind}
            look.step(rigs[id],fighter,false,t+wind/2,1/60)
            look.render(t+wind/2,fighters,{},nil,{{x=1,z=1,item=3}},{x=10,z=0})
            t+=wind
            fighter.wind=nil
        end
        look.action(event,rigs,t)
        local zones={}
        if (id==2 or id==5) and index==4 then zones={{x=14,z=1,bow=id==5}} end
        local found=0
        for j=1,15 do
            look.step(rigs[id],fighter,false,t+j/60,1/60)
            look.render(t+j/60,fighters,zones)
            for _,part in rigs[id].model.Parent:GetChildren() do
                if part:IsA("Part") and part.Transparency<1 then
                    for _,n in {part.CFrame:GetComponents()} do assert(n==n and math.abs(n)<1000) end
                    found+=1
                end
            end
        end
        assert(found>0, fighter.class.." missing motion for "..index)
        t+=1
        look.render(t,fighters,{})
        for _,part in rigs[id].model.Parent:GetChildren() do
            if part:IsA("Part") then assert(part.Transparency==1) end
        end
    end
end
print("PASS five basic attack poses, twenty skills with wind-up, finite segment transforms and effect cleanup")
fs.writeFile("build/geometry.json",json.encode("json",data))
-- Lune has no running input events or computed UI layout. Stub only these.
local signal={Connect=function()end}
r.implementMethod("Instance","WaitForChild",function(i,name) return i:FindFirstChild(name) end)
r.implementMethod("Instance","GetPropertyChangedSignal",function() return signal end)
r.implementProperty("GuiButton","Activated",function() return signal end)
local hudCode=client.HUD.Source:gsub("root%.AbsoluteSize","Vector2.new(1280,720)")
local dock=lua.load(client.Dock.Source,{environment=env})()
env.script={Parent={WaitForChild=function(_,k) return ({Dock=dock,Look=look})[k] end}}
env.require=function(mod) if mod==dock or mod==look then return mod end;assert(mod==shared.Arena);return A end
local hud=lua.load(hudCode,{environment=env})()
local fakePlayer=r.Instance.new("Folder")
local gui=r.Instance.new("Folder")
gui.Name="PlayerGui";gui.Parent=fakePlayer
for _,touch in {false,true} do
    local view=hud.new(fakePlayer,shared.Command,touch)
    local packet={cd={0,0,0,0},ranking=fighters,actors=fighters,phase="ready",result="Empate",finish=305}
    view:update(packet,nil,nil,0);assert(view:menu())
    for _,phase in {"ready","fight","results"} do
        packet.phase=phase
        view:update(packet,fighters[1],fighters[2],1)
        assert(not view:menu())
    end
    packet.actors={fighters[1]}
    view:update(packet,fighters[1],nil,2)
    packet.docked=true
    packet.wait=true
    packet.profile=require("../src/Inventory").read(A,{item=3,class="Tidekeeper",owned={1,2,3},last={items={3},won=true,deaths=1,kills=2}})
    view:update(packet,fighters[1],nil,3)
    assert(view:menu() and not view.live)
    packet.wait=false
    view:update(packet,nil,nil,4)
    assert(view:menu())
end
print("PASS HUD construction, menu, countdown, round, results (mock input events)")

-- Run the actual LocalScript with a virtual keyboard, display and remote endpoints.
local function event()
    return {Connect=function(self,callback) self.fire=callback end}
end
local incoming=event()
local cursor=r.Vector2.new(250,300)
local shift=false
local input={TouchEnabled=false,MouseEnabled=true,IsKeyDown=function()return shift end,InputBegan=event(),TouchTap=event(),
    GetFocusedTextBox=function() return nil end,GetMouseLocation=function() return cursor end}
local lastAction
local function branch(children)
    function children:WaitForChild(k) return assert(self[k],k) end
    return children
end
local command={FireServer=function(_,...) lastAction={...} end}
local render
local services={
    Players={LocalPlayer=fakePlayer},UserInputService=input,
    RunService={BindToRenderStep=function(_,_,_,callback) render=callback end},
    ReplicatedStorage=branch({Arena=A,Snapshot={OnClientEvent=incoming},Command=command})
}
local scene=branch({Harbor=world.Harbor,CurrentCamera={
    ViewportSize=r.Vector2.new(1280,720),
    WorldToViewportPoint=function(_,v) return r.Vector3.new(610,390-v.Y*9,1),true end,
    ViewportPointToRay=function() return {Origin=r.Vector3.new(-18,27,0),Direction=r.Vector3.new(0,-1,0)} end
}})
local context=table.clone(env)
context.game={GetService=function(_,k) return assert(services[k],k) end}
context.script={Parent=branch({Look=look,HUD=hud})}
context.require=function(v) return v end
context.workspace=scene
lua.load(client.Play.Source,{environment=context})()
assert(lastAction[1]=="hello")
local sample={id=1,actors=fighters,fx={},zones={},ranking=fighters,phase="fight",practice=false,
    t=6,finish=305,target=2,cd={0,0,0,0}}
incoming.fire(sample)
render(1/30)
assert(scene.CurrentCamera.CameraType==r.Enum.CameraType.Scriptable)
for _,key in {"A","S","D","T","F","E"} do
    input.InputBegan.fire({KeyCode=r.Enum.KeyCode[key]},false)
end
assert(lastAction[1]=="hello","A key sent an implicit attack or movement")
render(1/60)
assert(input.MouseIconEnabled==false)
cursor=r.Vector2.new(610,360)
local click={UserInputType=r.Enum.UserInputType.MouseButton1}
input.InputBegan.fire(click,false)
assert(lastAction[1]=="skill" and lastAction[2]==3 and lastAction[3]==2)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="focus" and lastAction[2]==2)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.Q},false)
assert(lastAction[1]=="skill" and lastAction[2]==1 and not lastAction[3])
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.W},false)
input.TouchTap.fire({cursor},false)
assert(lastAction[1]=="skill" and lastAction[2]==2 and lastAction[3]==2)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.X},false)
assert(lastAction[1]=="focus" and lastAction[2]==false)
local mark
look.waypoint=function(x,z) mark={x,z} end
cursor=r.Vector2.new(110,310)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.Three},false)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="go" and lastAction[2]==-18 and lastAction[3]==0)
assert(mark[1]==-18 and mark[2]==0)
cursor=r.Vector2.new(610,360)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="focus" and lastAction[2]==2,"Ground did not cancel the aiming cursor")
-- The mock projects the opponent at X=610 with normal half-width 32.13.
cursor=r.Vector2.new(653,360)
render(1/60)
assert(input.MouseIconEnabled==false)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="go","Basic attack was unintentionally enlarged")
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.W},false)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="skill" and lastAction[2]==2 and lastAction[3]==2,"W lost the extra margin")
cursor=r.Vector2.new(659,360)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.Two},false)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="go","Click too far from enemy accepted")
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.W},false)
input.TouchTap.fire({r.Vector2.new(665,360)},false)
assert(lastAction[1]=="skill" and lastAction[2]==2 and lastAction[3]==2)
cursor=r.Vector2.new(610,360)
sample.actors={fighters[1]}
sample.target=-1
incoming.fire(sample)
render(1/30)
sample.actors=fighters
incoming.fire(sample)
render(1/30)
-- With the cursor on a character, R still sends ground coordinates, never an id.
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.F1},false)
sample.id=2
incoming.fire(sample)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.R},false)
local function cursorRay(x)
    return function() return {Origin=r.Vector3.new(x,27,0),Direction=r.Vector3.new(0,-1,0)} end
end
scene.CurrentCamera.ViewportPointToRay=cursorRay(37)
render(1/30)
local before=lastAction
input.InputBegan.fire(click,false)
assert(lastAction==before,"invalid landing unexpectedly walked, attacked or spent the spell")
scene.CurrentCamera.ViewportPointToRay=cursorRay(8)
render(1/30)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="flask" and lastAction[2]==8 and lastAction[3]==0)
sample.actors={fighters[2]}
incoming.fire(sample)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.Four},false)
scene.CurrentCamera.ViewportPointToRay=cursorRay(3)
render(1/30)
input.TouchTap.fire({cursor},false)
assert(lastAction[1]=="flask" and lastAction[2]==3 and lastAction[3]==0)
sample.sandbox=true
incoming.fire(sample)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.F1},false)
assert(lastAction[1]=="portal")
sample.id=4
sample.actors=fighters
incoming.fire(sample)
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.Q},false)
assert(lastAction[1]=="skill" and lastAction[2]==1 and lastAction[3]==nil)
shift=true
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.Two},false)
input.InputBegan.fire(click,false)
assert(lastAction[1]=="skill" and lastAction[2]==2 and lastAction[3] and lastAction[3]~=4)
print("PASS client startup, QWER and numeric shortcuts, click margin, touch, stealth, F1 and Shift support (mock services)")
