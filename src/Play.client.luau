local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
pcall(function()
    game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
end)
local A=require(RS:WaitForChild("Arena"))
local cmd=RS:WaitForChild("Command")
local net=RS:WaitForChild("Snapshot")
local Look=require(script.Parent:WaitForChild("Look"))
local HUD=require(script.Parent:WaitForChild("HUD"))
local touch=UIS.TouchEnabled
local ui=HUD.new(player,cmd,touch)
local camera=workspace.CurrentCamera
local visual,zones={},{}
local snapshot,received=nil,0
local mine,target=nil,nil
local V=Vector3.new
local cover=workspace:WaitForChild("Harbor"):WaitForChild("Cover")
local walls={}
for i in A.cover do
    local g=cover:WaitForChild("Cover"..i)
    walls[i]={parts=g:GetDescendants(),hidden=false}
end
-- A few overlapping roof panels fade while a fighter is behind the building.
local function roofs(people)
    for i,w in walls do
        local b=A.cover[i]
        local fade=false
        for _,a in people do
            if a.hp>0 and math.abs(a.x-b[1])<b[3]/2+2 and a.z<b[2] and
                a.z>b[2]-b[4]/2-(if b[5]=="house" then 13 else 5) then
                fade=true;break
            end
        end
        if fade~=w.hidden then
            for _,p in w.parts do if p:IsA("BasePart") then p.LocalTransparencyModifier=if fade then 0.8 else 0 end end
            w.hidden=fade
        end
    end
end
net.OnClientEvent:Connect(function(packet,msg)
    if not packet then ui:notify(msg);return end
    if packet.docked and not packet.profile and snapshot then packet.profile=snapshot.profile end
    snapshot,received=packet,os.clock()
    local active={}
    mine,target=nil,nil
    for _,a in packet.actors do
        if a.id==packet.id then mine=a end
        if a.id==packet.target then target=a end
        local old=visual[a.id]
        if old and (old.class~=a.class or old.weapon~=(a.mods and a.mods.weapon) or old.rank~=(a.mods and a.mods.rank)) then old.model:Destroy();visual[a.id]=nil end
        if not visual[a.id] then visual[a.id]=Look.new(a,a.id==packet.id) end
        active[a.id]=true
    end
    for id,v in visual do
        if not active[id] then Look.forget(id);v.model:Destroy();visual[id]=nil end
    end
    for _,event in packet.fx do
        Look.action(event,visual,packet.t)
        if event.kind=="swing" and event.actor==packet.id then ui.hitAt=packet.t end
        if event.kind=="reveal" and event.actor==packet.id then ui:notify("¡Sigilo revelado!") end
        if event.kind=="reveal" and event.other==packet.id then ui:notify("Revelaron tu posición") end
        if event.kind=="skill" and event.actor==packet.id and mine then
            ui:notify(A.spec(mine).skills[event.n].name)
        end
        if event.kind=="kill" then
            local names={}
            for _,a in packet.ranking do names[a.id]=a.name end
            ui:notify((names[event.actor] or "Pirata").." eliminó a "..(names[event.other] or "su rival"))
        end
    end
    for i,area in packet.zones do
        if not zones[i] or zones[i].expiry~=area.expiry or zones[i].owner~=area.owner then
            if zones[i] then zones[i].part:Destroy() end
            zones[i]={part=Look.zone(area),expiry=area.expiry,owner=area.owner}
        end
    end
    for i=#zones,#packet.zones+1,-1 do zones[i].part:Destroy();zones[i]=nil end
    roofs(packet.actors)
    ui:update(packet,mine,target,packet.t)
end)
-- The cursor and the click share a hit test on the rendered character.
local function pickAt(pos,pad)
    local pick,best=nil,math.huge
    local extra=if ui.armed and not ui:ground() then A.skillPad else 0
    for _,a in snapshot.actors do
        if a.id~=mine.id and a.hp>0 and visual[a.id] then
            local at=visual[a.id].pos
            local center,visible=camera:WorldToViewportPoint(at+V(0,3.4,0))
            if not visible then continue end
            local top=camera:WorldToViewportPoint(at+V(0,7,0))
            local foot=camera:WorldToViewportPoint(at)
            local height=math.abs(top.Y-foot.Y)
            local width=math.max(23,height*0.51)+math.abs(top.X-foot.X)/2
            local dx=math.abs((top.X+foot.X)/2-pos.X)
            local dz=math.abs((top.Y+foot.Y)/2-pos.Y)
            local halfW,halfH=width+pad,height*0.5+10+pad
            if dx<=halfW+extra and dz<=halfH+extra then
                -- A direct click always wins over another actor's extra margin.
                local d=dx*dx+dz*dz+(if dx>halfW or dz>halfH then 1e8 else 0)
                if d<best then pick=a.id;best=d end
            end
        end
    end
    return pick
end
local function floorPoint(pos)
    local ray=camera:ViewportPointToRay(pos.X,pos.Y)
    if ray.Direction.Y>=0 then return nil end
    return ray.Origin-ray.Direction*((ray.Origin.Y-0.5)/ray.Direction.Y)
end
local function pointAt(pos,pad)
    if not ui.live or not camera then return end
    if ui:ground() then
        local spot=floorPoint(pos)
        if not spot then return end
        local ok,reason=A.flaskSpot(mine.x,mine.z,spot.X,spot.Z,A.spec(mine).skills[4])
        if not ok then ui:notify(reason);return end
        ui.armed=nil
        cmd:FireServer("flask",spot.X,spot.Z)
        return
    end
    local pick=pickAt(pos,pad)
    if pick then ui:enemy(pick);return end
    ui.armed=nil
    local spot=floorPoint(pos)
    if not spot then return end
    local x,z=A.destination(spot.X,spot.Z,mine.x,mine.z)
    cmd:FireServer("go",x,z)
    Look.waypoint(x,z)
end
local key=Enum.KeyCode
local skills={[key.One]=1,[key.Two]=2,[key.Three]=3,[key.Four]=4}
for i,name in A.keys do skills[key[name]]=i end
UIS.InputBegan:Connect(function(input,used)
    if not ui.live then return end
    if input.KeyCode==key.Escape then ui.armed=nil;return end
    if used or UIS:GetFocusedTextBox() then return end
    local k=input.KeyCode
    if k==key.F1 then ui:portal()
    elseif skills[k] then
        local aid=mine.class=="Tidekeeper" and (UIS:IsKeyDown(key.LeftShift) or UIS:IsKeyDown(key.RightShift))
        ui:choose(skills[k],aid)
    elseif k==key.X then ui:stop()
    elseif input.UserInputType==Enum.UserInputType.MouseButton1 then pointAt(UIS:GetMouseLocation(),0)
    elseif input.UserInputType==Enum.UserInputType.MouseButton2 then ui.armed=nil end
end)
UIS.TouchTap:Connect(function(points,used)
    if not used and points[1] then pointAt(points[1],12) end
end)
local custom=false
local function pointer()
    local pt=if ui.live and UIS.MouseEnabled then UIS:GetMouseLocation() else nil
    local show=ui:pointer(pt,pt~=nil and pickAt(pt,0)~=nil)
    if show~=custom then
        custom=show
        UIS.MouseIconEnabled=not custom
    end
end
local function fireGuide()
    ui.fireReason=nil
    if not ui.live or not ui:ground() then return nil end
    local sk=A.spec(mine).skills[4]
    local g={px=mine.x,pz=mine.z,range=sk.range,radius=sk.radius}
    if UIS.MouseEnabled then
        local spot=floorPoint(UIS:GetMouseLocation())
        if spot then
            g.x,g.z=spot.X,spot.Z
            g.valid,ui.fireReason=A.flaskSpot(mine.x,mine.z,g.x,g.z,sk)
        end
    end
    return g
end
local camFocus=V(0,0,0)
local nextHUD=0
local zoom=78
Run:BindToRenderStep("HarborCamera",Enum.RenderPriority.Camera.Value+5,function(dt)
    camera=workspace.CurrentCamera
    if not camera then return end
    local now=os.clock()
    local t=if snapshot then snapshot.t+math.min(0.18,now-received) else 0
    if snapshot then
        for _,a in snapshot.actors do Look.step(visual[a.id],a,snapshot.target==a.id,t,dt,mine and mine.class=="Tidekeeper" and a.id~=mine.id and A.execute(a)) end
        if now>nextHUD then
            nextHUD=now+0.1
            ui:update(snapshot,mine,target,t)
        end
    end
    local size=camera.ViewportSize
    local aspect=size.X/math.max(1,size.Y)
    local f=if mine then visual[mine.id].pos else V(0,0,0)
    if mine and target then
        local delta=visual[target.id].pos-f
        f+=delta*math.min(0.3,11/math.max(1,delta.Magnitude))
    end
    local desired=V(math.clamp(f.X,-55,55),1,math.clamp(f.Z,-40,40))
    camFocus=camFocus:Lerp(desired,1-math.exp(-10*dt))
    local desiredZoom=if mine then 59 else 101
    if mine and target then desiredZoom=math.clamp(43+(visual[target.id].pos-visual[mine.id].pos).Magnitude*0.69,48,64) end
    zoom+=(desiredZoom-zoom)*(1-math.exp(-5*dt))
    local distance=zoom*math.clamp(1/aspect,1,1.68)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.FieldOfView=48
    camera.CFrame=CFrame.lookAt(camFocus+V(0,0.85,0.527)*distance,camFocus)
    camera.Focus=CFrame.new(camFocus)
    if snapshot then Look.render(t,snapshot.actors,snapshot.zones,fireGuide(),snapshot.loot,snapshot.portal) end
    pointer()
end)
cmd:FireServer("hello")
