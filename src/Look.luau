-- Local low-poly pirates and short-lived combat effects. No avatar downloads.
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Look={}
local Motion=require(script.Parent:WaitForChild("Motion"))
local motion=Motion.new()
local V,C=Vector3.new,CFrame.new
local function rot(x,y,z) return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z)) end
local rgb=Color3.fromHex
local colors={navy="162232",leather="653E32",brass="F8BA53",sail="FFEECA",skin="D99260",boot="392E36"}
local art=Instance.new("Folder")
art.Name="LocalPirates"
art.Parent=workspace
local function part(parent,size,color,shape)
    local p=Instance.new("Part")
    p.Size=size
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.Color=rgb(color)
    p.Material=Enum.Material.SmoothPlastic
    p.Shape=shape or Enum.PartType.Block
    p.TopSurface=Enum.SurfaceType.Smooth
    p.BottomSurface=Enum.SurfaceType.Smooth
    p.Parent=parent
    return p
end
local function effect(size,at,color,shape,alpha)
    local p=part(art,size,color,shape)
    p.CFrame=at
    p.Material=Enum.Material.Neon
    p.Transparency=alpha or 0
    p.CastShadow=false
    return p
end
local function fade(p,d,props)
    props.Transparency=1
    Tween:Create(p,TweenInfo.new(d,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
    Debris:AddItem(p,d+0.05)
end
local function label(parent,sz,pos)
    local l=Instance.new("TextLabel")
    l.Font=Enum.Font.GothamBold
    l.BackgroundTransparency=1
    l.TextStrokeTransparency=0.28
    l.TextSize=sz
    l.TextColor3=Color3.new(1,1,1)
    l.Position=UDim2.fromOffset(0,pos)
    l.Size=UDim2.new(1,0,0,sz+4)
    l.Parent=parent
    return l
end
local function billboard(parent,w,h)
    local gui=Instance.new("BillboardGui")
    gui.Size=UDim2.fromOffset(w,h)
    gui.AlwaysOnTop=true
    gui.LightInfluence=0
    gui.Parent=parent
    return gui
end
local function marker(width,color)
    local q=effect(V(0.1,width,width),C(0,-10,0),color,Enum.PartType.Cylinder,0.55)
    return q
end
function Look.new(a,me)
    local dual=a.class=="Corsair"
    local m=Instance.new("Model")
    m.Name=a.name
    m.Parent=art
    local v={class=a.class,id=a.id,model=m,bits={},me=me,pos=V(a.x,0,a.z),yaw=0,swing=0,
        tint=if me then "53FFD8" else "FF6456",phase=(a.id%5)*0.8}
    local mods=a.mods or {}
    local weapon=mods.weapon
    v.weapon,v.rank=weapon,mods.rank
    v.style=if weapon=="Longbow" then "Bow" else a.class
    local edge=if (mods.rank or 1)>1 then mods.hue else "CEE9F4"
    local function piece(size,frame,color,parent,sphere)
        local p=part(m,size,color,if sphere then Enum.PartType.Ball else nil)
        table.insert(v.bits,{part=p,frame=frame,limb=parent,color=p.Color})
        return p
    end
    local mage=a.class=="Stormcaller"
    local staff=mage or a.class=="Tidekeeper"
    local gem=if (mods.rank or 1)>1 then edge elseif weapon=="Sacred Staff" then "FFD378" elseif mage then "B18BFF" else "64FFE4"
    local coat=if dual then "1A727F" elseif mage then "443C92" elseif staff then "168A72" else "993838"
    piece(V(2,1.95,1.16),C(0,2.5,0),coat)
    piece(V(1.25,1.88,1.22),C(0,2.5,0),colors.sail)
    piece(V(2.1,0.45,1.34),C(0,1.94,0),colors.leather)
    piece(V(0.53,0.45,0.12),C(0,1.94,-0.7),colors.brass)
    piece(V(2.23,0.55,1.45),C(0,3.26,0),colors.navy)
    piece(V(1.72,0.42,1.48),C(0,3.52,0),v.tint)
    piece(V(0.59,1.75,0.14),C(0.64,2.88,0.84)*rot(-18,0,18),v.tint)
    local head=piece(V(1.6,1.42,1.39),C(0,4.33,0),colors.skin)
    for _,s in {-1,1} do
        local arm="arm"..s
        local leg="leg"..s
        piece(V(0.14,0.24,0.11),C(s*0.36,4.34,-0.71),colors.navy)
        piece(V(0.43,0.27,1.31),C(s*0.69,4.79,0.06),colors.boot)
        piece(V(0.78,1.4,0.8),C(0,-0.53,0),colors.navy,leg)
        piece(V(0.92,0.71,1.13),C(0,-1.05,-0.08),colors.boot,leg)
        piece(V(0.93,0.16,1.14),C(0,-0.76,-0.08),colors.leather,leg)
        piece(V(0.77,1.23,0.84),C(0,-0.4,0),coat,arm)
        piece(V(0.88,0.34,0.93),C(0,-0.81,0),colors.brass,arm)
        piece(V(0.64,0.65,0.71),C(0,-1.15,0),colors.skin,arm)
        if dual then
            piece(V(0.25,0.25,1.21),C(0,-1.1,-0.22),colors.leather,arm)
            piece(V(0.43,1.14,0.23),C(0,-1.13,-0.67),colors.brass,arm)
            local short=weapon=="Twin Daggers"
            piece(V(.27,.5,if short then 1.38 else 2.55),C(0,-.92,if short then -1.43 else -2.03)*rot(10,0,0),edge,arm)
            piece(V(.22,.34,if short then .49 else .86),C(0,if short then -.75 else -.54,if short then -2.15 else -3.35)*rot(32,0,0),colors.sail,arm)
        elseif weapon=="Longbow" and s==1 then
            piece(V(.23,1.2,.28),C(0,-1,-.77),colors.leather,arm)
            for _,sign in {-1,1} do
                piece(V(.22,1.38,.26),C(0,-1+sign*1.12,-.57)*rot(sign*19,0,0),colors.brass,arm)
                piece(V(.19,1.12,.21),C(0,-1+sign*2,-.03)*rot(sign*42,0,0),edge,arm)
                piece(V(.047,2.68,.047),C(0,-1+sign*1.16,.88)*rot(-sign*24,0,0),colors.sail,arm)
            end
            piece(V(.085,.085,3.2),C(0,-1,-.26),colors.sail,arm)
            piece(V(.21,.21,.46),C(0,-1,-1.87),edge,arm)
        elseif staff and s==1 then
            piece(V(.24,4.8,.24),C(0,0,-.42),colors.leather,arm)
            piece(V(.48,.4,.48),C(0,1.76,-.42),colors.brass,arm)
            piece(V(.85,1.15,.85),C(0,2.45,-.42),gem,arm,true)
            if weapon=="Storm Staff" or weapon=="Sacred Staff" then
                for k=1,8 do
                    local theta=math.pi*k/4
                    piece(V(.72,.15,.21),C(.86*math.sin(theta),2.46+.86*math.cos(theta),-.42)*rot(0,0,-k*45),colors.brass,arm)
                end
            else for _,k in {-1,1} do
                piece(V(.22,1.5,.25),C(k*.54,2.28,-.42)*rot(0,0,k*(if mage then -18 else 23)),colors.brass,arm)
            end end
        elseif s==1 then
            piece(V(0.46,0.91,0.52),C(0,-1.11,-0.16)*rot(20,0,0),colors.leather,arm)
            piece(V(0.61,0.64,2.55),C(0,-0.62,-1.12),colors.navy,arm)
            piece(V(0.74,0.75,0.46),C(0,-0.62,-2.35),if mods.rank and mods.rank>1 then edge else colors.brass,arm)
            piece(V(0.21,0.4,0.25),C(0,-0.24,-0.35),colors.brass,arm)
        end
    end
    piece(V(1.78,0.62,1.56),C(0,4.98,0),if dual then "B8373F" else colors.navy)
    if staff then
        piece(V(2.64,0.32,2.05),C(0,5.1,0),coat)
        piece(V(1.86,.61,1.72),C(0,5.44,0),if mage then coat else colors.sail)
        piece(V(1.45,.29,1.5),C(0,5.87,0),colors.brass)
        if mage then piece(V(1,0.77,1.2),C(0,6.26,0)*rot(0,0,18),coat) end
        piece(V(.6,.67,.44),C(0,5.4,-.96),gem,nil,true)
        piece(V(2.1,2.9,.36),C(0,2.62,1.04)*rot(-16,0,0),coat)
    elseif dual then
        piece(V(0.56,0.48,0.5),C(-0.78,4.97,0.73),"BA393C")
        piece(V(0.42,1.6,0.21),C(-1.2,4.46,1)*rot(12,0,-30),"BA393C")
    else
        piece(V(3.06,0.31,2.3),C(0,5.12,0),colors.navy)
        piece(V(1.78,0.71,1.64),C(0,5.55,0),colors.navy)
        for _,sign in {-1,1} do
            piece(V(1.28,0.72,2.14),C(sign*1.05,5.36,0)*rot(0,0,sign*20),colors.navy)
            piece(V(1.26,0.15,2.2),C(sign*1.05,5.76,0)*rot(0,0,sign*20),colors.brass)
        end
    end
    v.gui=billboard(head,132,38)
    v.gui.StudsOffsetWorldSpace=V(0,3.35,0)
    v.name=label(v.gui,13,0)
    local back=Instance.new("Frame")
    back.Position=UDim2.fromOffset(17,20)
    back.Size=UDim2.fromOffset(98,8)
    back.BackgroundColor3=rgb(colors.navy)
    back.BorderSizePixel=0
    back.Parent=v.gui
    v.bar=back:Clone()
    v.bar.Position=UDim2.fromOffset(1,1)
    v.bar.BackgroundColor3=rgb(v.tint)
    v.bar.Parent=back
    v.mark=marker(5.6,v.tint)
    v.mark.Parent=m
    return v
end
function Look.step(v,a,target,t,dt,solar)
    local new=V(a.x,0,a.z)
    v.pos=if (new-v.pos).Magnitude>7 then new else v.pos:Lerp(new,1-math.exp(-25*dt))
    if a.hp<=0 then v.model.Parent=nil;return end
    v.model.Parent=art
    local pos=v.pos
    if math.abs(a.fx)+math.abs(a.fz)>0.001 then
        local yaw=math.atan2(-a.fx,-a.fz)
        v.yaw+=math.atan2(math.sin(yaw-v.yaw),math.cos(yaw-v.yaw))*(1-math.exp(-26*dt))
    end
    local stride=if a.moving then math.sin(t*15+v.phase) else 0
    local twist,step,bob,rx,ry,rz,lx,ly,lz,hit=motion:pose(a.id,t,a.wind,v.style)
    local root=C(pos+V(0,0.39+math.abs(stride)*0.19+bob,0))*CFrame.Angles(0,v.yaw,0)*C(0,0,-step)
    local body=root*rot(0,twist,0)
    local limbs={
        leg1=root*C(0.47,1.43,0)*rot(36*stride,0,0),
        ["leg-1"]=root*C(-0.47,1.43,0)*rot(-36*stride,0,0),
        arm1=body*C(1.27,3.22,0)*rot(14-stride*8+rx,ry,8+rz),
        ["arm-1"]=body*C(-1.27,3.22,0)*rot(13+stride*8+lx,ly,-8+lz)
    }
    local alpha=if a.hide>t then 0.68 elseif a.safe>t then 0.33 else 0
    for _,bit in v.bits do
        bit.part.CFrame=(limbs[bit.limb] or body)*bit.frame
        if hit>0 or v.lit then bit.part.Color=bit.color:Lerp(Color3.new(1,0.86,0.67),hit*0.88) end
        bit.part.Transparency=alpha
    end
    v.lit=hit>0
    v.mark.CFrame=C(pos+V(0,0.565,0))*rot(0,0,90)
    v.mark.Transparency=if target then 0.25 elseif v.me then 0.6 else 0.93
    local state=if a.stun>t then "ATURDIDO" elseif a.mute>t then "SILENCIO" elseif a.hide>t then "SIGILO"
        elseif a.safe>t then "PROTECCIÓN" elseif a.slow>t then "LENTO" elseif a.rage>t then "FURIA" else a.name
    if a.wind then state="CAST  "..string.format("%.1f",math.max(0,a.wind.finish-t)).." s" end
    if a.extract then state="EXTRAYENDO" end
    v.name.Text=(if solar then "☀ " elseif target then "▼ " else "")..state
    v.name.TextColor3=rgb(if solar then "FFDC72" else v.tint)
    v.bar.Size=UDim2.fromOffset(math.clamp(96*a.hp/a.max,0,96),6)
end
-- Reuse the same local segments between frames. No instances replicate.
local pool,used,palette={},0,{}
local function line(x,y,z,u,v,w,width,color,alpha)
    if width<0.025 or alpha<0.035 or used>=540 then return end
    local a,b=V(x,y,z),V(u,v,w)
    local length=(a-b).Magnitude
    if length<0.01 then return end
    used+=1
    if not pool[used] then pool[used]=effect(V(1,1,1),C(),"FFFFFF") end
    local p=pool[used]
    palette[color]=palette[color] or rgb(color)
    p.Color=palette[color];p.Transparency=1-alpha
    p.Size=V(width,width,length+width*0.33)
    p.CFrame=CFrame.lookAt((a+b)/2,b,if math.abs(a.Y-b.Y)>length*0.99 then V(1,0,0) else V(0,1,0))
end
function Look.forget(id)
    motion:clear(id)
end
function Look.render(t,actors,zones,guide,loot,portal)
    local old=used;used=0
    if guide then Motion.guide(guide,line) end
    motion:draw(t,actors,zones,line)
    Motion.world(t,loot or {},portal,line)
    for i=used+1,old do pool[i].Transparency=1 end
end
local lane=0
function Look.action(e,actors,t)
    local attacker=actors[e.actor]
    if not attacker then return end
    local delay=motion:push(e,attacker.style,t)
    if e.kind=="hit" then
        lane=lane%3+1
        local dx=(if e.u>=e.x then 1 else -1)*({1.6,3.65,2.45})[lane]
        local start=V(e.u+dx,5.1,e.v-1.05)
        local dot=effect(V(0.1,0.1,0.1),C(start),"FFFFFF",nil,1)
        local gui=billboard(dot,146,68)
        local l=label(gui,if e.n>=20 then 33 else 23,3)
        l.Text="−"..e.n
        l.TextColor3=rgb(if attacker.me then (if e.n>=20 then "FFCC52" else "FFF9D1") else "FF9078")
        l.Font=Enum.Font.GothamBlack
        l.TextTransparency=1;l.TextStrokeTransparency=1
        Tween:Create(l,TweenInfo.new(0.065,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,false,delay),
            {TextTransparency=0,TextStrokeTransparency=0.1}):Play()
        Tween:Create(dot,TweenInfo.new(0.76,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,false,delay),
            {Position=start+V(dx*0.57,7.4,-1.1)}):Play()
        task.delay(0.46+delay,function()
            if l.Parent then Tween:Create(l,TweenInfo.new(0.28),{TextTransparency=1,TextStrokeTransparency=1}):Play() end
        end)
        Debris:AddItem(dot,0.8+delay)
    end
end
function Look.zone(area)
    local p=marker((area.radius or 6)*2,if area.bow then "29C4CB" else "FF5D15")
    p.CFrame=C(area.x,0.52,area.z)*rot(0,0,90)
    p.Transparency=0.68
    return p
end
function Look.waypoint(x,z)
    local mark=marker(2.8,"FCEFA8")
    mark.CFrame=C(x,0.65,z)*rot(0,0,90)
    fade(mark,0.65,{Size=V(0.1,0.5,0.5)})
end
return Look
