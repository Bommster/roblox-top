local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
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
local previous=Vector2.zero
local lastInput=0
local moveAt=0
local dragging,stick=nil,Vector2.zero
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
    snapshot,received=packet,os.clock()
    local active={}
    mine,target=nil,nil
    for _,a in packet.actors do
        if a.id==packet.id then mine=a end
        if a.id==packet.target then target=a end
        local old=visual[a.id]
        if old and old.class~=a.class then old.model:Destroy();visual[a.id]=nil end
        if not visual[a.id] then visual[a.id]=Look.new(a,a.id==packet.id) end
        active[a.id]=true
    end
    for id,v in visual do
        if not active[id] then Look.forget(id);v.model:Destroy();visual[id]=nil end
    end
    for _,event in packet.fx do
        Look.action(event,visual,packet.t)
        if event.kind=="skill" and event.actor==packet.id and mine then
            ui:notify(A[mine.class].skills[event.n].name)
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
local function pointAt(pos)
    if not mine or ui:menu() then return end
    local pick,best=nil,if touch then 51 else 36
    for _,a in snapshot.actors do
        if a.id~=mine.id and a.hp>0 then
            local pix,visible=camera:WorldToViewportPoint(V(a.x,3.1,a.z))
            local d=(Vector2.new(pix.X,pix.Y)-pos).Magnitude
            if visible and d<best then pick=a.id;best=d end
        end
    end
    if pick then cmd:FireServer("focus",pick);return end
    local ray=camera:ViewportPointToRay(pos.X,pos.Y)
    if ray.Direction.Y>=0 then return end
    local spot=ray.Origin-ray.Direction*(ray.Origin.Y/ray.Direction.Y)
    if A.clear(spot.X,spot.Z,A.radius) then
        cmd:FireServer("go",spot.X,spot.Z)
        Look.waypoint(spot.X,spot.Z)
    end
end
local key=Enum.KeyCode
local skills={[key.Q]=1,[key.E]=2,[key.R]=3,[key.F]=4,[key.One]=1,[key.Two]=2,[key.Three]=3,[key.Four]=4}
local function updateStick(input)
    local origin=ui.stick.AbsolutePosition+ui.stick.AbsoluteSize/2
    local offset=Vector2.new(input.Position.X,input.Position.Y)-origin
    stick=offset/math.max(40,offset.Magnitude)
    ui.knob.Position=UDim2.new(0.5,stick.X*31,0.5,stick.Y*31)
end
UIS.InputBegan:Connect(function(input,used)
    if not mine or ui:menu() then return end
    if input.UserInputType==Enum.UserInputType.Touch and not dragging then
        local center=ui.stick.AbsolutePosition+ui.stick.AbsoluteSize/2
        if (Vector2.new(input.Position.X,input.Position.Y)-center).Magnitude<66 then
            dragging=input;updateStick(input);return
        end
    end
    if used then return end
    local k=input.KeyCode
    if skills[k] then cmd:FireServer("skill",skills[k])
    elseif k==key.T then cmd:FireServer("focus","nearest")
    elseif k==key.X then cmd:FireServer("focus",false)
    elseif input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.MouseButton2 then
        pointAt(UIS:GetMouseLocation())
    end
end)
UIS.TouchTap:Connect(function(points,used)
    if used or not points[1] then return end
    local center=ui.stick.AbsolutePosition+ui.stick.AbsoluteSize/2
    if (points[1]-center).Magnitude>66 then pointAt(points[1]) end
end)
UIS.InputChanged:Connect(function(i) if i==dragging then updateStick(i) end end)
UIS.InputEnded:Connect(function(i)
    if i==dragging then dragging=nil;stick=Vector2.zero;ui.knob.Position=UDim2.fromScale(0.5,0.5) end
end)
local function down(k) return if UIS:IsKeyDown(k) then 1 else 0 end
local function movement()
    if UIS:GetFocusedTextBox() or ui:menu() then return Vector2.zero end
    if stick.Magnitude>0.08 then return stick end
    return Vector2.new(down(key.D)-down(key.A),down(key.S)-down(key.W))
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
        for _,a in snapshot.actors do Look.step(visual[a.id],a,snapshot.target==a.id,t,dt) end
        Look.render(t,snapshot.actors,snapshot.zones)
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
    if not mine then return end
    local m=movement()
    if ((m-previous).Magnitude>0.08 and (now-lastInput>0.06 or m.Magnitude==0)) or (m.Magnitude>0 and now>=moveAt) then
        cmd:FireServer("move",m.X,m.Y)
        lastInput=now
        previous=m
        moveAt=now+0.18
    end
end)
cmd:FireServer("hello")
