-- Local low-poly pirates and short-lived combat effects. No avatar downloads.
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Look={}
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
local function pulse(pos,color,d)
    local p=effect(V(0.6,0.6,0.6),C(pos),color,Enum.PartType.Ball,0.28)
    fade(p,0.37,{Size=V(d,d,d)})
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
    local v={class=a.class,model=m,bits={},me=me,pos=V(a.x,0,a.z),yaw=0,swing=0,
        tint=if me then "53FFD8" else "FF6456",phase=(a.id%5)*0.8}
    local function piece(size,frame,color,parent,sphere)
        local p=part(m,size,color,if sphere then Enum.PartType.Ball else nil)
        table.insert(v.bits,{part=p,frame=frame,limb=parent})
        return p
    end
    local coat=if dual then "1A727F" else "993838"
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
            piece(V(0.27,0.5,2.55),C(0,-0.92,-2.03)*rot(10,0,0),"CEE9F4",arm)
            piece(V(0.22,0.34,0.86),C(0,-0.54,-3.35)*rot(32,0,0),colors.sail,arm)
        elseif s==1 then
            piece(V(0.46,0.91,0.52),C(0,-1.11,-0.16)*rot(20,0,0),colors.leather,arm)
            piece(V(0.61,0.64,2.55),C(0,-0.62,-1.12),colors.navy,arm)
            piece(V(0.74,0.75,0.46),C(0,-0.62,-2.35),colors.brass,arm)
            piece(V(0.21,0.4,0.25),C(0,-0.24,-0.35),colors.brass,arm)
        end
    end
    piece(V(1.78,0.62,1.56),C(0,4.98,0),if dual then "B8373F" else colors.navy)
    if dual then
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
function Look.step(v,a,target,t,dt)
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
    local root=C(pos+V(0,0.39+math.abs(stride)*0.23,0))*CFrame.Angles(0,v.yaw,0)
    local attack=math.max(0,v.swing-t)/0.3
    local limbs={
        leg1=root*C(0.47,1.43,0)*rot(36*stride,0,0),
        ["leg-1"]=root*C(-0.47,1.43,0)*rot(-36*stride,0,0),
        arm1=root*C(1.27,3.22,0)*rot(18-stride*8+25*attack,50*attack,8),
        ["arm-1"]=root*C(-1.27,3.22,0)*rot(13+stride*8+24*attack,-32*attack,-8)
    }
    local alpha=if a.hide>t then 0.68 elseif a.safe>t then 0.33 else 0
    for _,bit in v.bits do
        bit.part.CFrame=(limbs[bit.limb] or root)*bit.frame
        bit.part.Transparency=alpha
    end
    v.mark.CFrame=C(pos+V(0,0.565,0))*rot(0,0,90)
    v.mark.Transparency=if target then 0.25 elseif v.me then 0.6 else 0.93
    local state=if a.stun>t then "ATURDIDO" elseif a.mute>t then "SILENCIO" elseif a.hide>t then "SIGILO"
        elseif a.safe>t then "PROTECCIÓN" elseif a.slow>t then "LENTO" elseif a.rage>t then "FURIA" else a.name
    v.name.Text=(if target then "▼ " else "")..state
    v.name.TextColor3=rgb(v.tint)
    v.bar.Size=UDim2.fromOffset(math.clamp(96*a.hp/a.max,0,96),6)
end
function Look.action(e,actors,t)
    local p=actors[e.actor]
    local start=V(e.x,3.5,e.z)
    local goal=V(e.u,3.5,e.v)
    if e.kind=="swing" or e.kind=="skill" then
        if not p then return end
        p.swing=t+0.3
        local dual=p.class=="Corsair"
        local col=if dual then "8AF8FF" else "FFC353"
        if dual and e.kind=="skill" and (e.n==1 or e.n==4) then
            pulse(start,if e.n==1 then "47BCE1" else "FF994B",6)
        elseif (start-goal).Magnitude>0.05 then
            local w=if e.kind=="skill" then 0.48 else 0.17
            local beam=effect(V(w,if dual then 0.76 else w,(start-goal).Magnitude),
                CFrame.lookAt((start+goal)/2,goal)*rot(0,0,if dual then 58 else 0),col)
            fade(beam,0.17,{})
            pulse(goal,col,if e.kind=="skill" then 4.9 else 2.6)
        end
    elseif e.kind=="hit" then
        local pnt=effect(V(0.1,0.1,0.1),C(goal+V(math.random(-2,2),1,0)),"FFFFFF",nil,1)
        local gui=billboard(pnt,115,42)
        local l=label(gui,if e.n>=21 then 26 else 20,0)
        l.Text="-"..e.n
        l.TextColor3=rgb(if e.n>=21 then "FFD04D" else "FFEDCF")
        Tween:Create(pnt,TweenInfo.new(0.63),{Position=pnt.Position+V(1.8,6,0)}):Play()
        Tween:Create(l,TweenInfo.new(0.34,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,0.29),
            {TextTransparency=1,TextStrokeTransparency=1}):Play()
        Debris:AddItem(pnt,0.68)
    elseif e.kind=="kill" then pulse(goal,"FF7049",9) end
end
function Look.zone(area)
    local p=marker(12,"FF5D15")
    p.CFrame=C(area.x,0.52,area.z)*rot(0,0,90)
    p.Transparency=0.35
    return p
end
function Look.waypoint(x,z)
    local mark=marker(2.8,"FCEFA8")
    mark.CFrame=C(x,0.65,z)*rot(0,0,90)
    fade(mark,0.65,{Size=V(0.1,0.5,0.5)})
end
return Look
