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
local function check(object,path)
    local original=fs.readFile("src/"..path..".luau"):gsub("\r\n","\n")
    assert(object.Source:gsub("\r\n","\n")==original,path.." differs in rbxl")
end
check(shared.Arena,"Arena");check(client.Play,"Play.client");check(client.Look,"Look")
check(client.HUD,"HUD");check(server.Simulation,"Simulation");check(server.Game,"Game.server")
local data={stage={},rigs={},cover=A.cover}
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
local look=lua.load(client.Look.Source,{environment=env})()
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
    data.rigs[class]=pieces
    a.hp=0;look.step(v,a,false,1.05,0.05);assert(v.model.Parent==nil)
    a.hp=120;look.step(v,a,true,1.1,0.05);assert(v.model.Parent)
    table.insert(fighters,a)
end
print("PASS rbxl: camera, remotes, scripts, cover,",#data.stage,"anchored parts and both pirate rigs")
fs.writeFile("build/geometry.json",json.encode("json",data))
-- Lune has no running input events or computed UI layout. Stub only these.
local signal={Connect=function()end}
r.implementMethod("Instance","WaitForChild",function(i,name) return i:FindFirstChild(name) end)
r.implementMethod("Instance","GetPropertyChangedSignal",function() return signal end)
r.implementProperty("GuiButton","Activated",function() return signal end)
local hudCode=client.HUD.Source:gsub("root%.AbsoluteSize","Vector2.new(1280,720)")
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
end
print("PASS HUD construction, menu, countdown, round, results (mock input events)")

-- Run the actual LocalScript with a virtual keyboard, display and remote endpoints.
local function event()
    return {Connect=function(self,callback) self.fire=callback end}
end
local incoming=event()
local input={TouchEnabled=false,InputBegan=event(),InputChanged=event(),InputEnded=event(),TouchTap=event(),
    GetFocusedTextBox=function() return nil end, IsKeyDown=function(_,k) return k==r.Enum.KeyCode.D end}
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
local scene=branch({Harbor=world.Harbor,CurrentCamera={ViewportSize=r.Vector2.new(1280,720)}})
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
assert(lastAction[1]=="move" and lastAction[2]==1 and lastAction[3]==0)
for i,k in {"Q","E","R","F"} do
    input.InputBegan.fire({KeyCode=r.Enum.KeyCode[k]},false)
    assert(lastAction[1]=="skill" and lastAction[2]==i)
end
input.InputBegan.fire({KeyCode=r.Enum.KeyCode.T},false)
assert(lastAction[1]=="focus" and lastAction[2]=="nearest")
sample.actors={fighters[1]}
sample.target=-1
incoming.fire(sample)
render(1/30)
sample.actors=fighters
incoming.fire(sample)
render(1/30)
print("PASS client startup, camera, keyboard input and disappearing/reappearing rival (mock services)")
